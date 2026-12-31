// Runs the Flutter integration test on a real iPhone (Firebase Test Lab).
// Looks up Flutter's test runner at run time, so no import is needed.
#import <XCTest/XCTest.h>
#import <objc/runtime.h>
#import <objc/message.h>

typedef void (^WBResults)(SEL testSelector, BOOL success, NSString *failureMessage);

@interface RunnerTests : XCTestCase
@end

@implementation RunnerTests

- (void)wbCheck:(BOOL)ok message:(NSString *)message {
  XCTAssertTrue(ok, @"%@", message ?: @"");
}

+ (NSArray<NSInvocation *> *)testInvocations {
  NSMutableArray<NSInvocation *> *list = [NSMutableArray array];
  Class runnerClass = NSClassFromString(@"FLTIntegrationTestRunner");
  Class me = self;
  void (^add)(SEL, BOOL, NSString *) = ^(SEL sel, BOOL ok, NSString *msg) {
    IMP imp = imp_implementationWithBlock(^(id _self) {
      [(RunnerTests *)_self wbCheck:ok message:msg];
    });
    class_addMethod(me, sel, imp, "v@:");
    NSMethodSignature *sig = [me instanceMethodSignatureForSelector:sel];
    NSInvocation *inv = [NSInvocation invocationWithMethodSignature:sig];
    inv.selector = sel;
    [list addObject:inv];
  };
  if (runnerClass == nil) {
    add(NSSelectorFromString(@"testFlutterRunnerMissing"), NO, @"FLTIntegrationTestRunner not in app");
    return list;
  }
  id runner = [[runnerClass alloc] init];
  WBResults results = ^(SEL sel, BOOL ok, NSString *msg) { add(sel, ok, msg); };
  ((void (*)(id, SEL, WBResults))objc_msgSend)(runner, NSSelectorFromString(@"testIntegrationTestWithResults:"), results);
  return list;
}

@end
