package main

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestRegistry(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "stdout.log"), []byte("UtilCoroutineTest.\r\n  coThread\r\n  CoThread\r\n"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := registry(dir, []string{"UtilCoroutineTest.CoThread", "UtilCoroutineTest.coThread"}); err != nil {
		t.Fatal(err)
	}
	if registry(dir, []string{"UtilCoroutineTest.CoThread", "UtilCoroutineTest.CoThread"}) == nil {
		t.Fatal("duplicate replaced a case-sensitive test")
	}
}

func TestCheckXML(t *testing.T) {
	dir := t.TempDir()
	names := []string{"HelloTest.test"}
	if _, err := checkXML(dir, names); err == nil {
		t.Fatal("accepted missing XML")
	}
	const valid = `<testsuites tests="1" errors="0" failures="0" disabled="0">
 <testsuite><testcase classname="HelloTest" name="test" status="run" result="completed"></testcase></testsuite>
 </testsuites>`
	for _, tc := range []struct{ name, old, new string }{
		{"valid", "", ""},
		{"override", "</testcase>", `<properties><property name="rpc_count" value="3"/></properties></testcase>`},
		{"skip", "</testcase>", "<skipped/></testcase>"},
		{"failure", "</testcase>", "<failure/></testcase>"},
		{"error", "</testcase>", "<error/></testcase>"},
		{"incomplete", "completed", "interrupted"},
		{"disabled", `disabled="0"`, `disabled="1"`},
		{"extra", `tests="1"`, `tests="2"`},
		{"wrong case", "HelloTest", "helloTest"},
		{"truncated", "</testsuites>", ""},
	} {
		t.Run(tc.name, func(t *testing.T) {
			body := strings.Replace(valid, tc.old, tc.new, 1)
			if err := os.WriteFile(filepath.Join(dir, "result.xml"), []byte(body), 0600); err != nil {
				t.Fatal(err)
			}
			if _, err := checkXML(dir, names); (err == nil) != (tc.name == "valid") {
				t.Fatalf("unexpected validation result: %v", err)
			}
		})
	}
}

func TestMixedGroupAndRetry(t *testing.T) {
	dir := t.TempDir()
	write := func(name, data string) {
		t.Helper()
		if err := os.WriteFile(filepath.Join(dir, name), []byte(data), 0600); err != nil {
			t.Fatal(err)
		}
	}
	names := []string{"Suite.good", "Suite.bad"}
	m := manifest{Groups: []group{{"a", names}, {"b", []string{"Suite.last"}}}}
	for _, g := range m.Groups {
		if err := os.Mkdir(filepath.Join(dir, g.ID), 0700); err != nil {
			t.Fatal(err)
		}
	}
	const report = `<testsuites tests="2" errors="0" failures="1" disabled="0"><testsuite>
 <testcase classname="Suite" name="good" status="run" result="completed"/>
 <testcase classname="Suite" name="bad" status="run" result="completed"><failure/><failure/></testcase>
 </testsuite></testsuites>`
	write("a/result.xml", report)
	failed, err := checkXML(filepath.Join(dir, "a"), names)
	if err != nil || len(failed) != 1 || failed[0] != "Suite.bad" {
		t.Fatalf("unexpected failures %v %v", failed, err)
	}
	write("stdout.log", "Suite.\n  good\n  bad\n  last\n")
	write("summary.log", "Manifest "+manifestSHA+"\nOK a\nFAILED b\nFAIL incomplete\n")
	all := append(names, "Suite.last")
	if _, err := previous(dir, m, all); err == nil {
		t.Fatal("reused failed XML")
	}
	good := strings.Replace(strings.Replace(report, "<failure/><failure/>", "", 1), `failures="1"`, `failures="0"`, 1)
	write("a/result.xml", good)
	status, err := previous(dir, m, all)
	if err != nil || !status["a"] || status["b"] {
		t.Fatalf("invalid reuse %v %v", status, err)
	}
	write("summary.log", "Manifest other\nOK a\nFAILED b\nFAIL incomplete\n")
	if _, err := previous(dir, m, all); err == nil {
		t.Fatal("accepted a different manifest")
	}
}
