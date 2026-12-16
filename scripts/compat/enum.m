// Use an original TARS 2.1.4.2 generated helper without editing its source.
#import "MttMethod.h"

int main(void) {
    @autoreleasepool {
        if ([MttMethodHelper stoe:@"MttMethod_BAD"] != TarsEnumUndefined) return 1;
        if ([MttMethodHelper _stoe:@"POST"] != MttMethod_POST) return 2;
        if (![[MttMethodHelper eto_s:MttMethod_POST] isEqualToString:@"POST"]) return 3;
        if ([MttMethodHelper _stoe:@"XXXX"] != TarsEnumUndefined) return 4;
    }
    return 0;
}
