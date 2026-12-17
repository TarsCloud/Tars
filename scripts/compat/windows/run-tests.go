// Windows x64 offline GoogleTest launcher. Only the packaging host needs Go.
package main

import (
	"context"
	"crypto/sha256"
	"encoding/json"
	"encoding/xml"
	"errors"
	"flag"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"slices"
	"strings"
	"time"
)

var manifestSHA string // set by the packager
type group struct {
	ID    string
	Tests []string
}
type manifest struct {
	Commit string
	Hashes map[string]string
	Groups []group
}

func checked(path, want string) ([]byte, error) {
	b, err := os.ReadFile(path)
	if err != nil {
		return nil, err
	}
	if fmt.Sprintf("%x", sha256.Sum256(b)) != want {
		return nil, fmt.Errorf("SHA256 mismatch: %s", path)
	}
	return b, nil
}

func (m manifest) verify(base string) ([]string, error) {
	seen := map[string]bool{}
	var names []string
	rpc := 0
	for _, g := range m.Groups {
		for _, name := range g.Tests {
			if seen[name] {
				return nil, fmt.Errorf("duplicate test %s", name)
			}
			seen[name] = true
			names = append(names, name)
			if strings.HasPrefix(name, "HelloTest.") {
				rpc++
			}
		}
	}
	if len(names) != 392 || rpc != 114 || len(m.Groups) != 69 {
		return nil, errors.New("invalid test plan")
	}
	for file, hash := range m.Hashes {
		if _, err := checked(filepath.Join(base, file), hash); err != nil {
			return nil, err
		}
	}
	return names, nil
}

func invoke(base, dir string, limit time.Duration, args ...string) error {
	if err := os.CopyFS(filepath.Join(dir, "unit-test"), os.DirFS(filepath.Join(base, "unit-test"))); err != nil {
		return err
	}
	out, err := os.Create(filepath.Join(dir, "stdout.log"))
	if err != nil {
		return err
	}
	defer out.Close()
	stderr, err := os.Create(filepath.Join(dir, "stderr.log"))
	if err != nil {
		return err
	}
	defer stderr.Close()
	ctx, cancel := context.WithTimeout(context.Background(), limit)
	defer cancel()
	cmd := exec.CommandContext(ctx, filepath.Join(base, "unit-test.exe"), append(args, "--gtest_color=no")...)
	cmd.Dir, cmd.Stdout, cmd.Stderr = dir, out, stderr
	err = cmd.Run()
	if ctx.Err() != nil {
		return fmt.Errorf("timeout after %s", limit)
	}
	return err
}

func match(want, got []string) error {
	if !slices.Equal(slices.Sorted(slices.Values(want)), slices.Sorted(slices.Values(got))) {
		return fmt.Errorf("test names differ (expected %d, received %d)", len(want), len(got))
	}
	return nil
}

func registry(dir string, expected []string) error {
	data, err := os.ReadFile(filepath.Join(dir, "stdout.log"))
	if err != nil {
		return err
	}
	entry := regexp.MustCompile(`^(\w+\.)$|^  (\w+)$`)
	var names []string
	var suite string
	for _, line := range strings.Split(strings.ReplaceAll(string(data), "\r", ""), "\n") {
		fields := entry.FindStringSubmatch(line)
		if fields == nil {
			continue
		}
		if fields[1] != "" {
			suite = fields[1]
		} else {
			names = append(names, suite+fields[2])
		}
	}
	return match(expected, names)
}

type testCase struct {
	Name       string     `xml:"name,attr"`
	Class      string     `xml:"classname,attr"`
	Status     string     `xml:"status,attr"`
	Result     string     `xml:"result,attr"`
	Failures   []struct{} `xml:"failure"`
	Skipped    *struct{}  `xml:"skipped"`
	Errors     *struct{}  `xml:"error"`
	Properties []struct {
		Name string `xml:"name,attr"`
	} `xml:"properties>property"`
}

func checkXML(dir string, expected []string) ([]string, error) {
	data, err := os.ReadFile(filepath.Join(dir, "result.xml"))
	if err != nil {
		return nil, err
	}
	var root struct {
		XMLName  xml.Name   `xml:"testsuites"`
		Count    int        `xml:"tests,attr"`
		Errors   string     `xml:"errors,attr"`
		Failed   string     `xml:"failures,attr"`
		Disabled string     `xml:"disabled,attr"`
		Cases    []testCase `xml:"testsuite>testcase"`
	}
	if err := xml.Unmarshal(data, &root); err != nil {
		return nil, err
	}
	if root.Count != len(expected) || root.Errors != "0" || root.Disabled != "0" {
		return nil, errors.New("invalid XML totals")
	}
	var names, failed []string
	for _, c := range root.Cases {
		name := c.Class + "." + c.Name
		if c.Status != "run" || c.Result != "completed" || c.Skipped != nil || c.Errors != nil {
			return nil, fmt.Errorf("incomplete test %s", name)
		}
		for _, p := range c.Properties {
			if p.Name == "rpc_count" {
				return nil, errors.New("RPC load override")
			}
		}
		names = append(names, name)
		if len(c.Failures) > 0 {
			failed = append(failed, name)
		}
	}
	if err := match(expected, names); err != nil {
		return nil, err
	}
	if root.Failed != fmt.Sprint(len(failed)) {
		return nil, errors.New("inconsistent XML failure count")
	}
	return failed, nil
}

// Never infer success from XML alone. A process can crash after writing it.
func previous(dir string, m manifest, names []string) (map[string]bool, error) {
	if err := registry(dir, names); err != nil {
		return nil, err
	}
	data, err := os.ReadFile(filepath.Join(dir, "summary.log"))
	if err != nil {
		return nil, err
	}
	lines := strings.Split(strings.TrimSpace(string(data)), "\n")
	if lines[0] != "Manifest "+manifestSHA || !strings.HasPrefix(lines[len(lines)-1], "FAIL ") {
		return nil, errors.New("expected a failed full run from this package")
	}
	status := map[string]bool{}
	for _, l := range lines {
		fields := strings.Fields(l)
		if len(fields) < 2 || (fields[0] != "OK" && fields[0] != "FAILED") {
			continue
		}
		if _, found := status[fields[1]]; found {
			return nil, errors.New("duplicate group status")
		}
		status[fields[1]] = fields[0] == "OK"
	}
	for _, g := range m.Groups {
		ok, found := status[g.ID]
		if !found {
			return nil, fmt.Errorf("missing previous status for %s", g.ID)
		}
		if ok {
			failed, err := checkXML(filepath.Join(dir, g.ID), g.Tests)
			if err != nil || len(failed) > 0 {
				return nil, fmt.Errorf("invalid previous XML for %s", g.ID)
			}
		}
	}
	return status, nil
}

func run(base, dir, retry string, log io.Writer) error {
	for _, kv := range os.Environ() {
		key, _, _ := strings.Cut(kv, "=")
		if strings.HasPrefix(strings.ToUpper(key), "GTEST_") || strings.EqualFold(key, "TARS_TEST_RPC_COUNT") {
			if err := os.Unsetenv(key); err != nil {
				return err
			}
		}
	}
	data, err := checked(filepath.Join(base, "manifest.json"), manifestSHA)
	if err != nil {
		return err
	}
	var m manifest
	if err = json.Unmarshal(data, &m); err != nil {
		return err
	}
	fmt.Fprintln(log, "Manifest", manifestSHA)
	fmt.Fprintf(log, "TarsCpp %s Windows x64, default load. Results in %s\n", m.Commit, dir)
	names, err := m.verify(base)
	if err != nil {
		return err
	}
	if err = invoke(base, dir, 2*time.Minute, "--gtest_list_tests"); err != nil {
		return err
	}
	if err = registry(dir, names); err != nil {
		return err
	}
	fmt.Fprintln(log, "Registry verified. 392 tests including 114 RPC.")
	var reuse map[string]bool
	if retry != "" {
		reuse, err = previous(retry, m, names)
		if err != nil {
			return err
		}
		fmt.Fprintln(log, "Retry failed groups from", retry)
	}
	passed, failedGroups, reused := 0, 0, 0
	for i, g := range m.Groups {
		if reuse[g.ID] {
			reused += len(g.Tests)
			passed += len(g.Tests)
			fmt.Fprintf(log, "REUSED %s (%d tests)\n", g.ID, len(g.Tests))
			continue
		}
		work := filepath.Join(dir, g.ID)
		fmt.Fprintf(log, "[%d/%d] %s (%d tests)\n", i+1, len(m.Groups), g.ID, len(g.Tests))
		if err = os.Mkdir(work, 0700); err != nil {
			return err
		}
		procErr := invoke(base, work, 30*time.Minute, "--gtest_filter="+strings.Join(g.Tests, ":"), "--gtest_output=xml:result.xml")
		failed, xmlErr := checkXML(work, g.Tests)
		if procErr != nil || xmlErr != nil || len(failed) > 0 {
			failedGroups++
			if xmlErr == nil && len(failed) > 0 {
				passed += len(g.Tests) - len(failed)
				fmt.Fprintf(log, "FAILED %s - %v, failed tests: %s\n", g.ID, procErr, strings.Join(failed, ", "))
			} else {
				fmt.Fprintf(log, "FAILED %s - process: %v, XML: %v\n", g.ID, procErr, xmlErr)
			}
			continue
		}
		passed += len(g.Tests)
		fmt.Fprintf(log, "OK %s (%d/392 verified)\n", g.ID, passed)
	}
	if failedGroups > 0 || passed != 392 {
		return fmt.Errorf("%d/392 passed, %d failed or unverified in %d groups", passed, 392-passed, failedGroups)
	}
	if retry != "" {
		fmt.Fprintf(log, "Combined result: %d reused, %d rerun\n", reused, 392-reused)
	}
	return nil
}

func main() {
	flag.Bool("ci", false, "noninteractive CMD invocation")
	retry := flag.String("retry-failed", "", "result directory of a failed full run")
	flag.Parse()
	if flag.NArg() != 0 {
		flag.Usage()
		os.Exit(2)
	}
	exe, err := os.Executable()
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	base := filepath.Dir(exe)
	results := filepath.Join(filepath.Dir(base), "results")
	if err = os.MkdirAll(results, 0700); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	dir, err := os.MkdirTemp(results, time.Now().Format("20060102-150405-"))
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	f, err := os.Create(filepath.Join(dir, "summary.log"))
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	log := io.MultiWriter(f, os.Stdout)
	if err = run(base, dir, *retry, log); err != nil {
		fmt.Fprintln(log, "FAIL", err)
		f.Close()
		os.Exit(1)
	}
	verdict := "PASS Windows x64 392/392 (114 RPC)"
	if *retry != "" {
		verdict = "PASS combined 392/392 (114 RPC)"
	}
	if _, err = fmt.Fprintln(log, verdict); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	if err = f.Close(); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
