//
// Copyright (C) 2026 Acoustic, L.P. All rights reserved.
//
// NOTICE: This file contains material that is confidential and proprietary to
// Acoustic, L.P. and/or other developers. No license is granted under any intellectual or
// industrial property rights of Acoustic, L.P. except as may be provided in an agreement with
// Acoustic, L.P. Any unauthorized copying or distribution of content from this file is
// prohibited.
//

@import XCTest;
@import Flutter;
@import connect_flutter_plugin;
@import Connect;
#import <objc/runtime.h>

/**
 * Behavioural contract of ConnectFlutterPlugin -handleMethodCall:result:, the safety net for the
 * Swift rewrite (CA-137704). Each of the 23 dispatch cases and the not-implemented fallback has a
 * test. A test asserts what the FlutterResult receives and, for the logging cases, what the plugin
 * hands to the Connect SDK.
 *
 * The plugin uses the SDK's singletons and has no seam for a fake, so the real plugin runs against
 * the real SDK inside the Runner host app. The ConnectCustomEvent logging methods the plugin calls
 * are replaced for the whole class: each call is recorded and returns YES without reaching the SDK.
 * The host app's own plugin instance also runs while the tests do, so a test finds its own calls by
 * the values it sent, never by counting.
 *
 * Method names are the ones the Dart side sends (lib/connect_flutter_plugin.dart); the plugin
 * matches them case-insensitively.
 */
@interface ConnectFlutterPlugin (Testing)
- (UIImage *)takeScreenShot;
@end

@interface ConnectFlutterPluginTests : XCTestCase
@property (nonatomic, strong) ConnectFlutterPlugin *plugin;
@end

static NSMutableArray<NSDictionary *> *sCalls;
static NSMutableDictionary<NSString *, NSValue *> *sOriginalImps;

static void RecordCall(NSString *selector, NSArray *arguments) {
    @synchronized (sCalls) {
        [sCalls addObject:@{@"selector": selector, @"arguments": arguments}];
    }
}

static void StubCustomEventMethod(SEL selector, id block) {
    Method method = class_getInstanceMethod([ConnectCustomEvent class], selector);
    NSCAssert(method != NULL, @"ConnectCustomEvent has no %@", NSStringFromSelector(selector));
    IMP original = method_setImplementation(method, imp_implementationWithBlock(block));
    sOriginalImps[NSStringFromSelector(selector)] = [NSValue valueWithPointer:(const void *)original];
}

static id OrNull(id value) {
    return value ?: [NSNull null];
}

@implementation ConnectFlutterPluginTests

#pragma mark - Fixture

+ (void)setUp {
    [super setUp];
    sCalls = [NSMutableArray array];
    sOriginalImps = [NSMutableDictionary dictionary];

    StubCustomEventMethod(@selector(logJSONMessagePayloadStr:), ^BOOL(id me, NSString *payload) {
        RecordCall(@"logJSONMessagePayloadStr:", @[OrNull(payload)]);
        return YES;
    });
    StubCustomEventMethod(@selector(logEvent:values:level:), ^BOOL(id me, NSString *name, NSDictionary *values, kConnectMonitoringLevelType level) {
        RecordCall(@"logEvent:values:level:", @[OrNull(name), OrNull(values), @(level)]);
        return YES;
    });
    StubCustomEventMethod(@selector(logSignal:), ^BOOL(id me, NSDictionary *values) {
        RecordCall(@"logSignal:", @[OrNull(values)]);
        return YES;
    });
    StubCustomEventMethod(@selector(logSignal:level:), ^BOOL(id me, NSDictionary *values, kConnectMonitoringLevelType level) {
        RecordCall(@"logSignal:level:", @[OrNull(values), @(level)]);
        return YES;
    });
    StubCustomEventMethod(@selector(logScreenViewContext:withClass:applicationContext:referrer:), ^BOOL(id me, NSString *name, NSString *cls, ConnectScreenViewType type, NSString *referrer) {
        RecordCall(@"logScreenViewContext:withClass:applicationContext:referrer:", @[OrNull(name), OrNull(cls), @(type), OrNull(referrer)]);
        return YES;
    });
    StubCustomEventMethod(@selector(logScreenViewPageName:), ^BOOL(id me, NSString *name) {
        RecordCall(@"logScreenViewPageName:", @[OrNull(name)]);
        return YES;
    });
    StubCustomEventMethod(@selector(logScreenLayoutWithViewController:andName:), ^BOOL(id me, UIViewController *controller, NSString *name) {
        RecordCall(@"logScreenLayoutWithViewController:andName:", @[OrNull(controller), OrNull(name)]);
        return YES;
    });
    StubCustomEventMethod(@selector(logScreenLayoutWithViewController:andDelay:andName:), ^BOOL(id me, UIViewController *controller, CGFloat delay, NSString *name) {
        RecordCall(@"logScreenLayoutWithViewController:andDelay:andName:", @[OrNull(controller), @(delay), OrNull(name)]);
        return YES;
    });
}

+ (void)tearDown {
    [sOriginalImps enumerateKeysAndObjectsUsingBlock:^(NSString *selector, NSValue *imp, BOOL *stop) {
        Method method = class_getInstanceMethod([ConnectCustomEvent class], NSSelectorFromString(selector));
        method_setImplementation(method, (IMP)imp.pointerValue);
    }];
    [super tearDown];
}

- (void)setUp {
    [super setUp];
    @synchronized (sCalls) {
        [sCalls removeAllObjects];
    }
    // -init reads ConnectResources.bundle (copied into Runner.app by the AcousticConnect pod) and
    // the plugin's AcousticConnectConfig.bundle; the SDK is already enabled by the host app's plugin.
    self.plugin = [[ConnectFlutterPlugin alloc] init];
    XCTAssertNotNil(self.plugin);
}

- (void)tearDown {
    self.plugin = nil;
    [super tearDown];
}

#pragma mark - Helpers

/**
 * Invokes a dispatch case and returns the value given to the FlutterResult. Every case answers
 * synchronously (the deferred cases answer nil before their queued work runs), so the result is
 * checked right after the call; a sentinel tells a nil result from no result.
 */
- (id)invoke:(NSString *)method arguments:(id)arguments {
    id result = [self invokeAllowingNoResult:method arguments:arguments];
    XCTAssertNotEqual(result, [self notCalled], @"FlutterResult was not invoked for '%@'", method);
    return result == [self notCalled] ? nil : result;
}

- (id)notCalled {
    static NSObject *notCalled;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ notCalled = [NSObject new]; });
    return notCalled;
}

- (id)invokeAllowingNoResult:(NSString *)method arguments:(id)arguments {
    FlutterMethodCall *call = [FlutterMethodCall methodCallWithMethodName:method arguments:arguments];
    __block id captured = [self notCalled];
    XCTAssertNoThrow([self.plugin handleMethodCall:call result:^(id _Nullable r) {
        captured = r;
    }], @"Dispatch of '%@' must not throw", method);
    return captured;
}

- (NSArray<NSDictionary *> *)callsTo:(NSString *)selector {
    @synchronized (sCalls) {
        return [sCalls filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"selector == %@", selector]];
    }
}

- (NSArray *)argumentsOfCallTo:(NSString *)selector matching:(BOOL (^)(NSArray *arguments))match {
    for (NSDictionary *call in [self callsTo:selector]) {
        if (match(call[@"arguments"])) {
            return call[@"arguments"];
        }
    }
    return nil;
}

/** The JSON messages given to logJSONMessagePayloadStr: with this message type. */
- (NSArray<NSDictionary *> *)messagesOfType:(NSInteger)type {
    NSMutableArray *messages = [NSMutableArray array];
    for (NSDictionary *call in [self callsTo:@"logJSONMessagePayloadStr:"]) {
        NSData *data = [call[@"arguments"][0] dataUsingEncoding:NSUTF8StringEncoding];
        NSDictionary *json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        if ([json isKindOfClass:[NSDictionary class]] && [json[@"type"] integerValue] == type) {
            [messages addObject:json];
        }
    }
    return messages;
}

- (NSDictionary *)messageOfType:(NSInteger)type matching:(BOOL (^)(NSDictionary *message))match {
    for (NSDictionary *message in [self messagesOfType:type]) {
        if (match(message)) {
            return message;
        }
    }
    return nil;
}

/** Waits for a message of this type that work the plugin queues gives to logJSONMessagePayloadStr:. */
- (NSDictionary *)waitForMessageOfType:(NSInteger)type matching:(BOOL (^)(NSDictionary *message))match {
    NSArray *call = [self waitForCallTo:@"logJSONMessagePayloadStr:" matching:^BOOL(NSArray *a) {
        NSData *data = [a[0] isKindOfClass:[NSString class]] ? [a[0] dataUsingEncoding:NSUTF8StringEncoding] : nil;
        NSDictionary *json = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        return [json isKindOfClass:[NSDictionary class]] && [json[@"type"] integerValue] == type && match(json);
    }];
    NSData *data = [call[0] dataUsingEncoding:NSUTF8StringEncoding];
    return data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
}

/** Waits for work the plugin queues on the main queue (logScreenLayout) to reach the SDK. */
- (NSArray *)waitForCallTo:(NSString *)selector matching:(BOOL (^)(NSArray *arguments))match {
    __block NSArray *found = nil;
    NSPredicate *predicate = [NSPredicate predicateWithBlock:^BOOL(id object, NSDictionary *bindings) {
        for (NSDictionary *call in [self callsTo:selector]) {
            if (match(call[@"arguments"])) {
                found = call[@"arguments"];
                return YES;
            }
        }
        return NO;
    }];
    XCTNSPredicateExpectation *expectation = [[XCTNSPredicateExpectation alloc] initWithPredicate:predicate object:nil];
    [self waitForExpectations:@[expectation] timeout:10];
    return found;
}

/** A file of the SDK's ConnectResources.bundle, which the AcousticConnect pod copies into Runner.app. */
- (NSString *)connectResource:(NSString *)name ofType:(NSString *)type {
    NSBundle *resources = [NSBundle bundleWithPath:[[NSBundle mainBundle] pathForResource:@"ConnectResources" ofType:@"bundle"]];
    NSString *path = [resources pathForResource:name ofType:type];
    XCTAssertNotNil(path, @"ConnectResources.bundle has no %@.%@", name, type);
    return path;
}

- (id)connectJSONResource:(NSString *)name {
    NSData *data = [NSData dataWithContentsOfFile:[self connectResource:name ofType:@"json"]];
    return data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
}

- (NSString *)uniqueName:(NSString *)prefix {
    return [NSString stringWithFormat:@"%@-%@", prefix, [NSUUID UUID].UUIDString];
}

#pragma mark - Getters

- (void)testGetPlatformVersion_returnsIOSAndTheSystemVersion {
    id result = [self invoke:@"getPlatformVersion" arguments:nil];

    NSString *expected = [@"iOS " stringByAppendingString:[UIDevice currentDevice].systemVersion];
    XCTAssertEqualObjects(result, expected);
}

- (void)testMethodNames_matchCaseInsensitively {
    id result = [self invoke:@"GETPLATFORMVERSION" arguments:nil];

    XCTAssertTrue([result isKindOfClass:[NSString class]] && [result hasPrefix:@"iOS "], @"got %@", result);
}

- (void)testGetConnectVersion_returnsLibraryVersionOfTheAdvancedConfig {
    id result = [self invoke:@"getConnectVersion" arguments:nil];

    NSString *expected = [self connectJSONResource:@"ConnectAdvancedConfig"][@"LibraryVersion"];
    XCTAssertNotNil(expected);
    XCTAssertEqualObjects(result, expected);
}

- (void)testGetConnectSessionId_returnsTheSDKSessionId {
    id result = [self invoke:@"getConnectSessionId" arguments:nil];

    XCTAssertEqualObjects(result, [[ConnectApplicationHelper sharedInstance] currentSessionId]);
}

- (void)testGetAppKey_returnsAppKeyOfTheBasicConfigPlist {
    id result = [self invoke:@"getAppKey" arguments:nil];

    // The SDK's bundled ConnectBasicConfig.plist, not the app's ConnectConfig.json.
    NSDictionary *basicConfig = [NSDictionary dictionaryWithContentsOfFile:[self connectResource:@"ConnectBasicConfig" ofType:@"plist"]];
    XCTAssertNotNil(basicConfig[@"AppKey"]);
    XCTAssertEqualObjects(result, basicConfig[@"AppKey"]);
}

- (void)testGetGlobalConfiguration_returnsAutoLayoutOfTheLayoutConfigAsJSON {
    id result = [self invoke:@"getGlobalConfiguration" arguments:nil];

    XCTAssertTrue([result isKindOfClass:[NSString class]], @"got %@", [result class]);
    id parsed = [NSJSONSerialization JSONObjectWithData:[result dataUsingEncoding:NSUTF8StringEncoding] options:0 error:nil];
    NSDictionary *expected = [self connectJSONResource:@"ConnectLayoutConfig"][@"AutoLayout"];
    XCTAssertNotNil(expected);
    XCTAssertEqualObjects(parsed, expected);
}

#pragma mark - Loggers that answer nil

- (void)testSetEnv_returnsNil {
    id result = [self invoke:@"setenv" arguments:@{@"screenw": @1170, @"screenh": @2532}];

    XCTAssertNil(result);
}

- (void)testPointerEvent_returnsNil {
    NSDictionary *args = @{
        @"action": @"DOWN",
        @"position": @{@"dx": @10.0, @"dy": @20.0},
        @"pressure": @1.0,
        @"kind": @0,
        @"timestamp": @"1000",
    };

    id result = [self invoke:@"pointerEvent" arguments:args];

    // The plugin logs nothing for a pointer event; it keeps the event for the next gesture
    // message (its down time and the last UP event), which this test host cannot observe.
    XCTAssertNil(result);
}

// gesture and screenView queue their work on a background queue, and that work starts with a
// screenshot. The tests below that wait for a message wait for that work; the two *_returnsNil
// tests check only the answer, as PR 36 did. No test shows a screen view with controls in its
// layout parameters reaching the SDK.

- (void)testGesture_returnsNil {
    NSDictionary *args = @{
        @"tlType": @"tap",
        @"id": @"widget-1",
        @"target": @"Button(tap)",
        @"data": [NSNull null],
        @"layoutParameters": @[],
    };

    id result = [self invoke:@"gesture" arguments:args];

    XCTAssertNil(result, @"gesture answers before its queued work runs");
}

// A tap on a widget with a Semantics identifier (CA-164568).
- (void)testGesture_tapWithSemanticsIdentifier_logsItAsTheControlId {
    NSString *identifier = [self uniqueName:@"btn_tap"];
    NSDictionary *args = @{
        @"tlType": @"tap",
        @"id": @"/RW/V/RV/MQ/Connect",
        @"target": @"Button(tap)",
        @"data": @{@"accessibility": @{@"id": identifier}},
        @"layoutParameters": @[],
    };
    [self invoke:@"pointerEvent" arguments:@{
        @"action": @"UP",
        @"position": @{@"dx": @10.0, @"dy": @20.0},
        @"pressure": @0.0,
        @"kind": @0,
        @"timestamp": @"1000",
    }];

    [self invoke:@"gesture" arguments:args];

    __block NSDictionary *control = nil;
    NSPredicate *logged = [NSPredicate predicateWithBlock:^BOOL(id object, NSDictionary *bindings) {
        NSDictionary *gesture = [self messageOfType:11 matching:^BOOL(NSDictionary *m) {
            return [[[[m valueForKeyPath:@"touches.control.accessibility.id"] firstObject] firstObject] isEqual:identifier];
        }];
        control = [[[gesture valueForKeyPath:@"touches.control"] firstObject] firstObject];
        return control != nil;
    }];
    [self waitForExpectations:@[[[XCTNSPredicateExpectation alloc] initWithPredicate:logged object:nil]] timeout:10];
    XCTAssertEqualObjects(control[@"id"], identifier);
    XCTAssertEqualObjects(control[@"idType"], @(-1));
}

- (void)testGesture_tapWithSemanticsIdentifier_logsAClickOnIt {
    NSString *identifier = [self uniqueName:@"btn_click"];
    NSString *untaggedId = [self uniqueName:@"/RW/V/RV/MQ/Untagged"];
    NSString *doubleTapId = [self uniqueName:@"btn_double"];
    [self invoke:@"pointerEvent" arguments:@{
        @"action": @"UP",
        @"position": @{@"dx": @10.0, @"dy": @20.0},
        @"pressure": @0.0,
        @"kind": @0,
        @"timestamp": @"1000",
    }];

    [self invoke:@"gesture" arguments:@{
        @"tlType": @"doubletap",
        @"id": @"/RW/V/RV/MQ/Connect",
        @"target": @"Button(tap)",
        @"data": @{@"accessibility": @{@"id": doubleTapId}},
        @"layoutParameters": @[],
    }];
    [self invoke:@"gesture" arguments:@{
        @"tlType": @"tap",
        @"id": untaggedId,
        @"target": @"Text",
        @"data": [NSNull null],
        @"layoutParameters": @[],
    }];
    [self invoke:@"gesture" arguments:@{
        @"tlType": @"tap",
        @"id": @"/RW/V/RV/MQ/Connect",
        @"target": @"Button(tap)",
        @"data": @{@"accessibility": @{@"id": identifier}},
        @"layoutParameters": @[],
    }];

    __block NSDictionary *click = nil;
    NSPredicate *logged = [NSPredicate predicateWithBlock:^BOOL(id object, NSDictionary *bindings) {
        click = [self messageOfType:4 matching:^BOOL(NSDictionary *m) {
            return [[m valueForKeyPath:@"target.accessibility.id"] isEqual:identifier];
        }];
        return click != nil;
    }];
    [self waitForExpectations:@[[[XCTNSPredicateExpectation alloc] initWithPredicate:logged object:nil]] timeout:10];
    XCTAssertEqualObjects(click[@"event"], (@{@"tlEvent": @"click", @"type": @"click"}));
    XCTAssertEqualObjects(click[@"target"][@"id"], identifier);
    XCTAssertEqualObjects(click[@"target"][@"idType"], @(-1));
    XCTAssertEqualObjects(click[@"focusInOffset"], @0);
    XCTAssertEqualObjects(click[@"target"][@"tlType"], @"canvas");
    XCTAssertEqualObjects(click[@"target"][@"type"], @"FlutterView");
    XCTAssertEqualObjects(click[@"target"][@"visitedCount"], @1);
    XCTAssertEqualObjects(click[@"target"][@"dwell"], @0);
    XCTAssertEqualObjects(click[@"target"][@"currState"], @{});
    XCTAssertEqualObjects(click[@"target"][@"prevState"], @{});
    NSDictionary *position = click[@"target"][@"position"];
    XCTAssertEqualObjects(position[@"x"], @0);
    XCTAssertEqualObjects(position[@"y"], @0);
    XCTAssertGreaterThan([position[@"width"] doubleValue], 0);
    XCTAssertGreaterThan([position[@"height"] doubleValue], 0);
    XCTAssertEqual([[position[@"relXY"] componentsSeparatedByString:@","] count], 2u);

    NSPredicate *otherClick = [NSPredicate predicateWithBlock:^BOOL(id object, NSDictionary *bindings) {
        return [self messageOfType:4 matching:^BOOL(NSDictionary *m) {
            return [[m valueForKeyPath:@"target.id"] isEqual:untaggedId]
                || [[m valueForKeyPath:@"target.accessibility.id"] isEqual:doubleTapId];
        }] != nil;
    }];
    XCTestExpectation *noOtherClick = [[XCTNSPredicateExpectation alloc] initWithPredicate:otherClick object:nil];
    noOtherClick.inverted = YES;
    [self waitForExpectations:@[noOtherClick] timeout:2];
}

- (void)testScreenView_returnsNil {
    NSDictionary *args = @{
        @"tlType": @"LOAD",
        @"logicalPageName": @"HomePage",
        @"layoutParameters": @[],
    };

    id result = [self invoke:@"screenview" arguments:args];

    XCTAssertNil(result, @"screenView answers before its delayed work runs");
}

- (NSDictionary *)pointerUpAtX:(double)x y:(double)y {
    return @{@"action": @"UP", @"position": @{@"dx": @(x), @"dy": @(y)}, @"pressure": @0.0, @"kind": @0, @"timestamp": @"2000"};
}

- (NSDictionary *)waitForGestureOf:(NSString *)widget {
    return [self waitForMessageOfType:11 matching:^BOOL(NSDictionary *m) {
        return [m[@"touches"][0][0][@"control"][@"id"] isEqual:widget];
    }];
}

/**
 * Waits until two screenshots the plugin takes, 0.3 s apart, are the same. Right after launch the
 * host app is still drawing, so two gestures would see different screens. It polls, because each
 * check compares a screenshot with the one before.
 */
- (void)waitForTheScreenToSettle {
    NSData *(^snapshot)(void) = ^NSData *{
        return UIImagePNGRepresentation([self.plugin takeScreenShot]);
    };
    NSData *last = snapshot();
    for (int i = 0; i < 30; i++) {
        [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.3]];
        NSData *now = snapshot();
        if ([now isEqualToData:last]) {
            return;
        }
        last = now;
    }
    XCTFail(@"The host app's screen kept changing for 9 s");
}

- (void)testGesture_tapIsPostedAtItsOwnPointerUp {
    NSString *widget = [self uniqueName:@"widget"];
    [self invoke:@"pointerEvent" arguments:[self pointerUpAtX:10 y:20]];

    // A later pointer-up has reached the plugin before the tap is logged.
    [self invoke:@"gesture" arguments:@{@"tlType": @"tap", @"id": widget, @"target": @"Button(tap)", @"data": [NSNull null],
                                        @"pointerEvent": [self pointerUpAtX:30 y:40], @"layoutParameters": @[]}];
    [self invoke:@"pointerEvent" arguments:[self pointerUpAtX:50 y:60]];

    NSDictionary *position = [self waitForGestureOf:widget][@"touches"][0][0][@"position"];
    XCTAssertEqualObjects(position[@"x"], @30);
    XCTAssertEqualObjects(position[@"y"], @40);
}

- (void)testGesture_eachGestureIsPostedOnAnUnchangedScreen {
    NSString *first = [self uniqueName:@"widget"];
    NSString *second = [self uniqueName:@"widget"];
    [self waitForTheScreenToSettle];

    [self invoke:@"pointerEvent" arguments:[self pointerUpAtX:30 y:40]];
    [self invoke:@"gesture" arguments:@{@"tlType": @"tap", @"id": first, @"target": @"Button(tap)", @"data": [NSNull null],
                                        @"pointerEvent": [self pointerUpAtX:30 y:40], @"layoutParameters": @[]}];
    XCTAssertNotNil([self waitForGestureOf:first]);
    // Nothing on screen changes between the two gestures.
    [self invoke:@"pointerEvent" arguments:[self pointerUpAtX:30 y:40]];
    [self invoke:@"gesture" arguments:@{@"tlType": @"doubleTap", @"id": second, @"target": @"Button(tap)", @"data": [NSNull null],
                                        @"pointerEvent": [self pointerUpAtX:30 y:40], @"layoutParameters": @[]}];

    XCTAssertEqualObjects([self waitForGestureOf:second][@"event"][@"tlEvent"], @"doubleTap");
}

- (void)testScreenView_logsEachLoadWithTheReferrerSent {
    NSString *first = [self uniqueName:@"Screen"];
    NSString *second = [self uniqueName:@"Screen"];

    [self invoke:@"screenview" arguments:@{@"tlType": @"LOAD", @"logicalPageName": first, @"layoutParameters": @[], @"referrer": @"Before"}];
    NSDictionary *firstLoad = [self waitForMessageOfType:2 matching:^BOOL(NSDictionary *m) {
        return [m[@"screenview"][@"name"] isEqual:first];
    }];
    // Nothing on screen changes between the two LOADs.
    [self invoke:@"screenview" arguments:@{@"tlType": @"LOAD", @"logicalPageName": second, @"layoutParameters": @[], @"referrer": first}];
    NSDictionary *secondLoad = [self waitForMessageOfType:2 matching:^BOOL(NSDictionary *m) {
        return [m[@"screenview"][@"name"] isEqual:second];
    }];
    XCTAssertEqualObjects(firstLoad[@"screenview"][@"referrer"], @"Before");
    XCTAssertEqualObjects(secondLoad[@"screenview"][@"referrer"], first);
    XCTAssertNotNil([self waitForMessageOfType:10 matching:^BOOL(NSDictionary *m) {
        return [m[@"layout"][@"name"] isEqual:second];
    }]);
}

- (NSUInteger)loadsOf:(NSString *)page {
    return [[self messagesOfType:2] filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSDictionary *m, NSDictionary *bindings) {
        return [m[@"screenview"][@"name"] isEqual:page] && [m[@"screenview"][@"type"] isEqual:@"LOAD"];
    }]].count;
}

// CA-161164: the Connect SDK refuses a LOAD of the screen on display until an UNLOAD (E2E SV-05).
- (void)testScreenView_relogOfTheScreenOnDisplayIsNotPosted {
    NSString *page = [self uniqueName:@"Catalog"];
    NSDictionary *load = @{@"tlType": @"LOAD", @"logicalPageName": page, @"layoutParameters": @[], @"referrer": @"Screen Views"};

    [self invoke:@"screenview" arguments:load];
    [self waitForMessageOfType:2 matching:^BOOL(NSDictionary *m) { return [m[@"screenview"][@"name"] isEqual:page]; }];
    [self invoke:@"screenview" arguments:@{@"tlType": @"LOAD", @"logicalPageName": page.uppercaseString, @"layoutParameters": @[], @"referrer": @"Screen Views"}];
    [self invoke:@"screenview" arguments:load];

    NSPredicate *relogged = [NSPredicate predicateWithBlock:^BOOL(id object, NSDictionary *bindings) {
        return [self loadsOf:page] + [self loadsOf:page.uppercaseString] > 1;
    }];
    XCTestExpectation *noRelog = [[XCTNSPredicateExpectation alloc] initWithPredicate:relogged object:nil];
    noRelog.inverted = YES;
    [self waitForExpectations:@[noRelog] timeout:2];

    // An UNLOAD ends the visit, also under a name other than the LOAD's: the navigator observer
    // UNLOADs a route under its route name, which an AutoLayout DisplayName renames in the LOAD.
    [self invoke:@"logScreenViewContextUnLoad" arguments:@{@"name": [self uniqueName:@"/route"], @"referrer": @"Screen Views"}];
    [self invoke:@"screenview" arguments:load];
    NSPredicate *loadedAgain = [NSPredicate predicateWithBlock:^BOOL(id object, NSDictionary *bindings) {
        return [self loadsOf:page] == 2;
    }];
    [self waitForExpectations:@[[[XCTNSPredicateExpectation alloc] initWithPredicate:loadedAgain object:nil]] timeout:10];
}

// A direct PluginConnect.onScreenview sends no layout parameters (CA-164569).
- (void)testScreenView_withoutLayoutParameters_logsALayoutWithNoControls {
    NSString *page = [self uniqueName:@"DirectSend"];
    NSDictionary *args = @{@"tlType": @"LOAD", @"logicalPageName": page, @"layoutParameters": [NSNull null]};

    [self invoke:@"screenview" arguments:args];

    __block NSDictionary *layout = nil;
    NSPredicate *logged = [NSPredicate predicateWithBlock:^BOOL(id object, NSDictionary *bindings) {
        layout = [self messageOfType:10 matching:^BOOL(NSDictionary *m) { return [m[@"layout"][@"name"] isEqual:page]; }];
        return layout != nil;
    }];
    [self waitForExpectations:@[[[XCTNSPredicateExpectation alloc] initWithPredicate:logged object:nil]] timeout:10];
    XCTAssertEqualObjects(layout[@"layout"][@"controls"], @[]);
}

- (void)testScreenView_logsNothingForAnEmptyOrNullName {
    NSString *after = [self uniqueName:@"Screen"];

    [self invoke:@"screenview" arguments:@{@"tlType": @"LOAD", @"logicalPageName": @"", @"layoutParameters": @[], @"referrer": @"Before"}];
    [self invoke:@"screenview" arguments:@{@"tlType": @"LOAD", @"logicalPageName": [NSNull null], @"layoutParameters": @[], @"referrer": @"Before"}];
    [self invoke:@"screenview" arguments:@{@"tlType": @"LOAD", @"logicalPageName": after, @"layoutParameters": @[], @"referrer": @"Before"}];
    [self waitForMessageOfType:2 matching:^BOOL(NSDictionary *m) {
        return [m[@"screenview"][@"name"] isEqual:after];
    }];

    for (NSDictionary *message in [self messagesOfType:2]) {
        NSObject *name = message[@"screenview"][@"name"];
        XCTAssertFalse([name isEqual:@""] || [name isEqual:[NSNull null]], @"screenview posted without a name: %@", message);
    }
}

- (void)testLogScreenLayout_withoutDelay_logsPageNameAndLayout {
    NSString *page = [self uniqueName:@"HomePage"];

    id result = [self invoke:@"logScreenLayout" arguments:@{@"tlType": @"layout", @"name": page}];

    XCTAssertNil(result);
    XCTAssertNotNil([self waitForCallTo:@"logScreenViewPageName:" matching:^BOOL(NSArray *a) {
        return [a[0] isEqual:page];
    }]);
    XCTAssertNotNil([self waitForCallTo:@"logScreenLayoutWithViewController:andName:" matching:^BOOL(NSArray *a) {
        return [a[1] isEqual:page];
    }]);
}

- (void)testLogScreenLayout_withDelay_logsLayoutAfterHalfASecond {
    NSString *page = [self uniqueName:@"HomePage"];

    // A third argument is read as the delay; any delay above 0 becomes 0.5 s.
    id result = [self invoke:@"logScreenLayout" arguments:@{@"tlType": @"layout", @"name": page, @"delay": @3}];

    XCTAssertNil(result);
    NSArray *call = [self waitForCallTo:@"logScreenLayoutWithViewController:andDelay:andName:" matching:^BOOL(NSArray *a) {
        return [a[2] isEqual:page];
    }];
    XCTAssertEqualWithAccuracy([call[1] doubleValue], 0.5, 0.0001);
}

- (void)testLogScreenViewContextUnload_logsAnUnloadWithFlutterClass {
    NSString *page = [self uniqueName:@"HomePage"];

    id result = [self invoke:@"logScreenViewContextUnLoad" arguments:@{@"name": page, @"referrer": @"LaunchPage"}];

    XCTAssertNil(result);
    NSArray *call = [self argumentsOfCallTo:@"logScreenViewContext:withClass:applicationContext:referrer:" matching:^BOOL(NSArray *a) {
        return [a[0] isEqual:page];
    }];
    XCTAssertNotNil(call);
    XCTAssertEqualObjects(call[1], ([NSString stringWithFormat:@"Flutter_%@", page]));
    XCTAssertEqualObjects(call[2], @(ConnectScreenViewTypeUnload));
    XCTAssertEqualObjects(call[3], @"LaunchPage");
}

- (void)testException_logsATypeSixMessage {
    NSString *name = [self uniqueName:@"FormatException"];
    NSDictionary *args = @{
        @"name": name,
        @"message": @"Unexpected token",
        @"stacktrace": @"#0 main\n#1 run",
        @"handled": @NO,
    };

    id result = [self invoke:@"exception" arguments:args];

    XCTAssertNil(result);
    NSDictionary *message = [self messageOfType:6 matching:^BOOL(NSDictionary *m) {
        return [m[@"exception"][@"name"] isEqual:name];
    }];
    XCTAssertEqualObjects(message[@"exception"][@"description"], @"Unexpected token");
    XCTAssertEqualObjects(message[@"exception"][@"stacktrace"], @"#0 main\n#1 run");
    XCTAssertEqualObjects(message[@"exception"][@"unhandled"], @YES, @"unhandled is the negation of handled");
}

/** Milliseconds since the SDK session started, the offset the SDK gives its own messages. */
- (unsigned long long)sdkSessionOffset {
    NSObject *manager = [NSClassFromString(@"TLFSessionManager") valueForKey:@"sharedInstance"];
    return [[manager valueForKey:@"timestampFromSessionStart"] unsignedLongLongValue];
}

- (void)testException_postsTheOffsetSinceTheSessionStarted {
    NSString *name = [self uniqueName:@"FormatException"];
    // A session at least a second old, so an offset of a few ms cannot pass.
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:1.0]];

    unsigned long long before = [self sdkSessionOffset];
    [self invoke:@"exception" arguments:@{@"name": name, @"message": @"m", @"stacktrace": @"s", @"handled": @YES}];
    unsigned long long after = [self sdkSessionOffset];

    NSDictionary *message = [self messageOfType:6 matching:^BOOL(NSDictionary *m) {
        return [m[@"exception"][@"name"] isEqual:name];
    }];
    unsigned long long offset = [message[@"offset"] unsignedLongLongValue];
    XCTAssertGreaterThanOrEqual(before, 1000ULL);
    XCTAssertGreaterThanOrEqual(offset, before);
    XCTAssertLessThanOrEqual(offset, after);
}

- (void)testScreenView_postsTheOffsetOfTheCallNotOfItsDelayedWork {
    NSString *page = [self uniqueName:@"Screen"];

    unsigned long long before = [self sdkSessionOffset];
    [self invoke:@"screenview" arguments:@{@"tlType": @"LOAD", @"logicalPageName": page, @"layoutParameters": @[]}];
    unsigned long long after = [self sdkSessionOffset];

    NSDictionary *load = [self waitForMessageOfType:2 matching:^BOOL(NSDictionary *m) {
        return [m[@"screenview"][@"name"] isEqual:page];
    }];
    NSDictionary *layout = [self waitForMessageOfType:10 matching:^BOOL(NSDictionary *m) {
        return [m[@"layout"][@"name"] isEqual:page];
    }];
    // The plugin logs the screen view 0.5 s after the call, once the screen is drawn.
    XCTAssertGreaterThanOrEqual([load[@"offset"] unsignedLongLongValue], before);
    XCTAssertLessThanOrEqual([load[@"offset"] unsignedLongLongValue], after);
    XCTAssertEqualObjects(layout[@"offset"], load[@"offset"]);
}

- (void)testGesture_postsTheOffsetOfTheCallNotOfItsDelayedWork {
    NSString *widget = [self uniqueName:@"widget"];
    [self invoke:@"pointerEvent" arguments:@{@"action": @"UP", @"position": @{@"dx": @30, @"dy": @40}, @"pressure": @0.0, @"kind": @0, @"timestamp": @"2000"}];

    unsigned long long before = [self sdkSessionOffset];
    [self invoke:@"gesture" arguments:@{@"tlType": @"tap", @"id": widget, @"target": @"Button(tap)", @"data": [NSNull null], @"layoutParameters": @[]}];
    unsigned long long after = [self sdkSessionOffset];

    NSDictionary *gesture = [self waitForMessageOfType:11 matching:^BOOL(NSDictionary *m) {
        return [m[@"touches"][0][0][@"control"][@"id"] isEqual:widget];
    }];
    // The plugin logs the gesture after taking a screenshot on another queue.
    XCTAssertGreaterThanOrEqual([gesture[@"offset"] unsignedLongLongValue], before);
    XCTAssertLessThanOrEqual([gesture[@"offset"] unsignedLongLongValue], after);
}

- (void)testException_postsUnhandledAsAJSONBoolean {
    NSString *unhandledName = [self uniqueName:@"StateError"];
    NSString *handledName = [self uniqueName:@"FormatException"];

    [self invoke:@"exception" arguments:@{@"name": unhandledName, @"message": @"m", @"stacktrace": @"s", @"handled": @NO}];
    [self invoke:@"exception" arguments:@{@"name": handledName, @"message": @"m", @"stacktrace": @"s", @"handled": @YES}];

    id unhandled = [self messageOfType:6 matching:^BOOL(NSDictionary *m) {
        return [m[@"exception"][@"name"] isEqual:unhandledName];
    }][@"exception"][@"unhandled"];
    id handled = [self messageOfType:6 matching:^BOOL(NSDictionary *m) {
        return [m[@"exception"][@"name"] isEqual:handledName];
    }][@"exception"][@"unhandled"];
    XCTAssertTrue(unhandled != nil && CFGetTypeID((__bridge CFTypeRef)unhandled) == CFBooleanGetTypeID(), @"posted %@, not true", unhandled);
    XCTAssertTrue(handled != nil && CFGetTypeID((__bridge CFTypeRef)handled) == CFBooleanGetTypeID(), @"posted %@, not false", handled);
    XCTAssertEqualObjects(unhandled, @YES);
    XCTAssertEqualObjects(handled, @NO);
}

- (void)testConnection_logsATypeThreeMessageWithNumbers {
    NSString *url = [NSString stringWithFormat:@"https://example.com/%@", [NSUUID UUID].UUIDString];
    NSDictionary *args = @{
        @"url": url,
        @"statusCode": @"200",
        @"responseDataSize": @"1024",
        @"initTime": @"1000",
        @"loadTime": @"1200",
        @"responseTime": @"1100",
        @"description": @"OK",
    };

    id result = [self invoke:@"connection" arguments:args];

    XCTAssertNil(result);
    NSDictionary *connection = [self messageOfType:3 matching:^BOOL(NSDictionary *m) {
        return [m[@"connection"][@"url"] isEqual:url];
    }][@"connection"];
    XCTAssertEqualObjects(connection[@"statusCode"], @200);
    XCTAssertEqualObjects(connection[@"responseDataSize"], @1024);
    XCTAssertEqualObjects(connection[@"initTime"], @1000);
    XCTAssertEqualObjects(connection[@"loadTime"], @1200);
    XCTAssertEqualObjects(connection[@"responseTime"], @1100);
    XCTAssertEqualObjects(connection[@"description"], @"OK");
}

- (void)testCustomEvent_withoutLogLevel_logsATypeFiveMessage {
    NSString *name = [self uniqueName:@"checkout"];

    id result = [self invoke:@"customevent" arguments:@{@"eventname": name, @"loglevel": [NSNull null], @"data": @{@"orderId": @"145667"}}];

    XCTAssertNil(result);
    NSDictionary *message = [self messageOfType:5 matching:^BOOL(NSDictionary *m) {
        return [m[@"customData"][@"name"] isEqual:name];
    }];
    XCTAssertEqualObjects(message[@"customData"][@"data"], @{@"orderId": @"145667"});
}

- (void)testCustomEvent_withoutLogLevel_keepsBoolAndNumberTypes {
    NSString *name = [self uniqueName:@"demoCustomEvent"];

    [self invoke:@"customevent" arguments:@{@"eventname": name, @"loglevel": [NSNull null], @"data": @{@"tier": @"pro", @"isTrial": @NO, @"seats": @2}}];

    NSDictionary *data = [self messageOfType:5 matching:^BOOL(NSDictionary *m) {
        return [m[@"customData"][@"name"] isEqual:name];
    }][@"customData"][@"data"];
    XCTAssertEqualObjects(data[@"tier"], @"pro");
    XCTAssertEqual(CFGetTypeID((__bridge CFTypeRef)data[@"isTrial"]), CFBooleanGetTypeID());
    XCTAssertEqualObjects(data[@"isTrial"], @NO);
    XCTAssertTrue([data[@"seats"] isKindOfClass:[NSNumber class]]);
    XCTAssertNotEqual(CFGetTypeID((__bridge CFTypeRef)data[@"seats"]), CFBooleanGetTypeID());
    XCTAssertEqualObjects(data[@"seats"], @2);
}

- (void)testCustomEvent_withLogLevel_callsLogEventWithThatLevel {
    NSString *name = [self uniqueName:@"checkout"];

    id result = [self invoke:@"customevent" arguments:@{@"eventname": name, @"loglevel": @2, @"data": @{@"orderId": @"145667"}}];

    XCTAssertNil(result);
    NSArray *call = [self argumentsOfCallTo:@"logEvent:values:level:" matching:^BOOL(NSArray *a) {
        return [a[0] isEqual:name];
    }];
    XCTAssertNotNil(call);
    XCTAssertEqualObjects(call[1], @{@"orderId": @"145667"});
    XCTAssertEqualObjects(call[2], @2);
}

- (void)testLogSignal_withoutLogLevel_callsLogSignal {
    NSDictionary *data = @{@"behaviorType": [self uniqueName:@"orderConfirmation"]};

    id result = [self invoke:@"logSignal" arguments:@{@"loglevel": [NSNull null], @"data": data}];

    XCTAssertNil(result);
    XCTAssertNotNil([self argumentsOfCallTo:@"logSignal:" matching:^BOOL(NSArray *a) {
        return [a isEqual:@[data]];
    }]);
}

- (void)testLogSignal_withLogLevel_callsLogSignalWithThatLevel {
    NSDictionary *data = @{@"behaviorType": [self uniqueName:@"orderConfirmation"]};

    id result = [self invoke:@"logSignal" arguments:@{@"loglevel": @1, @"data": data}];

    XCTAssertNil(result);
    XCTAssertNotNil([self argumentsOfCallTo:@"logSignal:level:" matching:^BOOL(NSArray *a) {
        return [a isEqual:(@[data, @1])];
    }]);
}

- (void)testFocusChanged_logsATypeFourMessage {
    NSString *widget = [self uniqueName:@"field"];

    id inResult = [self invoke:@"focuschanged" arguments:@{@"widgetId": widget, @"x": @"1.0", @"y": @"2.0", @"focused": @"true"}];
    id outResult = [self invoke:@"focuschanged" arguments:@{@"widgetId": widget, @"x": @"1.0", @"y": @"2.0", @"focused": @"false"}];

    XCTAssertNil(inResult);
    XCTAssertNil(outResult);
    NSArray *types = [[self messagesOfType:4] filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"event.tlType == %@", widget]];
    XCTAssertEqualObjects([types valueForKeyPath:@"event.type"], (@[@"OnFocusChange_In", @"OnFocusChange_Out"]));
    XCTAssertEqualObjects([types valueForKeyPath:@"event.tlEvent"], (@[@"textChange", @"textChange"]));
}

#pragma mark - Performance (answers the SDK's BOOL)

- (void)testLogPerformanceEvent_logsATypeSevenMessageAndAnswersTheSDKResult {
    NSDictionary *args = @{
        @"navigationType": @"0",
        @"redirectCount": @"3",
        @"navigationStart": @"1000",
        @"unloadEventStart": @"0",
        @"unloadEventEnd": @"0",
        @"redirectStart": @"0",
        @"redirectEnd": @"0",
        @"loadEventStart": @"1100",
        @"loadEventEnd": @"1234567",
    };

    id result = [self invoke:@"logPerformanceEvent" arguments:args];

    XCTAssertEqualObjects(result, @YES, @"the logJSONMessagePayloadStr: answer, which the stub sets to YES");
    NSDictionary *performance = [self messageOfType:7 matching:^BOOL(NSDictionary *m) {
        return [m[@"performance"][@"timing"][@"loadEventEnd"] isEqual:@1234567];
    }][@"performance"];
    XCTAssertEqualObjects(performance[@"navigation"], (@{@"type": @"NAVIGATE", @"redirectCount": @3}));
    XCTAssertEqualObjects(performance[@"timing"][@"navigationStart"], @1000);
    XCTAssertEqualObjects(performance[@"timing"][@"fetchStart"], @(-1));
}

#pragma mark - Configuration items

// Keys of their own, so the SDK settings the host app uses are left as they were.

- (void)testSetAndGetBooleanConfigItem_roundTripThroughTealeafModule {
    for (NSNumber *value in @[@NO, @YES]) {
        id set = [self invoke:@"setBooleanConfigItemForKey" arguments:@{@"key": @"F6TestBoolItem", @"value": value, @"moduleName": @"Tealeaf"}];
        // "Tealeaf" is the plugin's alias for the SDK's TLFCoreModule.
        id get = [self invoke:@"getBooleanConfigItemForKey" arguments:@{@"key": @"F6TestBoolItem", @"moduleName": @"TLFCoreModule"}];

        XCTAssertEqualObjects(set, @YES);
        XCTAssertEqualObjects(get, value);
    }
}

- (void)testSetAndGetStringConfigItem_roundTrip {
    NSString *value = [NSString stringWithFormat:@"10.0.%u.1", arc4random_uniform(200)];

    id set = [self invoke:@"setStringItemForKey" arguments:@{@"key": @"F6TestStringItem", @"value": value, @"moduleName": @"Tealeaf"}];
    id get = [self invoke:@"getStringItemForKey" arguments:@{@"key": @"F6TestStringItem", @"moduleName": @"Tealeaf", @"theDefault": @""}];

    XCTAssertEqualObjects(set, @YES);
    XCTAssertEqualObjects(get, value);
}

- (void)testSetAndGetNumberConfigItem_roundTrip {
    NSNumber *value = @(1000 + arc4random_uniform(1000));

    id set = [self invoke:@"setNumberItemForKey" arguments:@{@"key": @"F6TestNumberItem", @"value": value, @"moduleName": @"Tealeaf"}];
    id get = [self invoke:@"getNumberItemForKey" arguments:@{@"key": @"F6TestNumberItem", @"moduleName": @"Tealeaf", @"theDefault": @0}];

    XCTAssertEqualObjects(set, @YES);
    XCTAssertEqualObjects(get, value);
}

- (void)testGetStringConfigItem_nonStringJSONValue_answersItAsJSONText {
    [self invoke:@"setStringItemForKey" arguments:@{@"key": @"F6JsonItem", @"value": @{@"a": @[@1, @2]}, @"moduleName": @"Tealeaf"}];

    id result = [self invoke:@"getStringItemForKey" arguments:@{@"key": @"F6JsonItem", @"moduleName": @"Tealeaf", @"theDefault": @""}];

    XCTAssertEqualObjects(result, @"{\"a\":[1,2]}");
}

- (void)testGetStringConfigItem_missingKey_neverAnswers {
    // Current gap, pinned so a rewrite changes it on purpose: no string and no JSON value means
    // the FlutterResult is never called, so the Dart future never completes.
    id result = [self invokeAllowingNoResult:@"getStringItemForKey"
                                   arguments:@{@"key": [self uniqueName:@"F6Missing"], @"moduleName": @"Tealeaf", @"theDefault": @""}];

    XCTAssertEqual(result, [self notCalled]);
}

#pragma mark - Fallback

- (void)testUnknownMethod_returnsFlutterMethodNotImplemented {
    id result = [self invoke:@"no such method" arguments:nil];

    XCTAssertEqualObjects(result, FlutterMethodNotImplemented);
}

- (void)testEmptyMethodName_returnsFlutterMethodNotImplemented {
    id result = [self invoke:@"" arguments:nil];

    XCTAssertEqualObjects(result, FlutterMethodNotImplemented);
}

- (void)testMaskText_hasNoIOSHandler {
    // The Dart side sends maskText; only Android handles it.
    id result = [self invoke:@"maskText" arguments:@{@"text": @"secret", @"page": @""}];

    XCTAssertEqualObjects(result, FlutterMethodNotImplemented);
}

#pragma mark - Malformed arguments

// Error handling differs per case; these tests pin it:
//   * Cases that read their arguments on the calling thread throw ParameterError for a missing
//     key, and handleMethodCall's @catch answers a FlutterError with that code.
//   * gesture and focuschanged catch the error themselves and answer nil.
//   * screenView reads its arguments in a block on a background queue and logScreenLayout in one
//     on the main queue; each answers nil, and its block catches a missing key and logs it.

- (void)assertParameterError:(NSString *)method arguments:(id)arguments {
    id result = [self invoke:method arguments:arguments];

    XCTAssertTrue([result isKindOfClass:[FlutterError class]], @"%@: got %@", method, [result class]);
    XCTAssertEqualObjects(((FlutterError *)result).code, @"ParameterError", @"%@", method);
}

- (void)testSetEnv_missingArguments_returnsParameterError {
    [self assertParameterError:@"setenv" arguments:@{}];
}

- (void)testPointerEvent_missingArguments_returnsParameterError {
    [self assertParameterError:@"pointerEvent" arguments:@{}];
}

- (void)testConnection_missingArguments_returnsParameterError {
    [self assertParameterError:@"connection" arguments:@{}];
}

- (void)testException_missingArguments_returnsParameterError {
    [self assertParameterError:@"exception" arguments:@{}];
}

- (void)testCustomEvent_missingArguments_returnsParameterError {
    [self assertParameterError:@"customevent" arguments:@{}];
}

- (void)testLogSignal_missingArguments_returnsParameterError {
    [self assertParameterError:@"logSignal" arguments:@{}];
}

- (void)testLogScreenViewContextUnload_missingArguments_returnsParameterError {
    [self assertParameterError:@"logScreenViewContextUnLoad" arguments:@{}];
}

- (void)testLogPerformanceEvent_missingArguments_returnsParameterError {
    [self assertParameterError:@"logPerformanceEvent" arguments:@{}];
}

- (void)testConfigItems_missingKey_returnParameterError {
    for (NSString *method in @[@"setBooleanConfigItemForKey", @"setStringItemForKey", @"setNumberItemForKey",
                               @"getBooleanConfigItemForKey", @"getStringItemForKey", @"getNumberItemForKey"]) {
        [self assertParameterError:method arguments:@{@"moduleName": @"Tealeaf"}];
    }
}

- (void)testGesture_malformedArguments_returnsNil {
    id result = [self invoke:@"gesture" arguments:@{}];

    XCTAssertNil(result, @"gesture catches the error in its queued block");
}

- (void)testFocusChanged_malformedArguments_returnsNilAndLogsNothing {
    NSString *widget = [self uniqueName:@"field"];

    id result = [self invoke:@"focuschanged" arguments:@{@"widgetId": widget}];

    XCTAssertNil(result, @"focuschanged catches the missing 'focused' itself");
    XCTAssertNil([self messageOfType:4 matching:^BOOL(NSDictionary *m) {
        return [m[@"event"][@"tlType"] isEqual:widget];
    }]);
}

- (void)testScreenViewAndLogScreenLayout_malformedArguments_answerNilAndKeepRunning {
    id screenViewResult = [self invoke:@"screenview" arguments:@{}];
    id layoutResult = [self invoke:@"logScreenLayout" arguments:@{}];

    XCTAssertNil(screenViewResult);
    XCTAssertNil(layoutResult);
    // The screenView block reads its arguments after 0.5 s, the logScreenLayout block on the next
    // main-queue turn; a missing key escaping either block would end the test process.
    XCTestExpectation *blocksRan = [self expectationWithDescription:@"both queued blocks had time to run"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [blocksRan fulfill];
    });
    [self waitForExpectations:@[blocksRan] timeout:10];
}

#pragma mark - Exceptions raised inside the SDK

// The Objective-C plugin caught an NSException raised inside an SDK call; the Swift plugin catches
// it through ConnectFlutterExceptionCatcher at the same places.

/// Invokes the method while the SDK's selector raises for an argument that contains the marker;
/// other callers, such as the host app's own plugin, still reach the recording stub.
- (id)invoke:(NSString *)method arguments:(id)arguments whileSDKRaisesIn:(SEL)selector forArgumentContaining:(NSString *)marker {
    Method sdkMethod = class_getInstanceMethod([ConnectCustomEvent class], selector);
    __block BOOL raised = NO;
    IMP recording = method_getImplementation(sdkMethod);
    method_setImplementation(sdkMethod, imp_implementationWithBlock(^BOOL(id me, id argument) {
        if (![[argument description] containsString:marker]) {
            return ((BOOL (*)(id, SEL, id))recording)(me, selector, argument);
        }
        raised = YES;
        [NSException raise:@"TestSDKException" format:@"raised inside %@", NSStringFromSelector(selector)];
        return NO;
    }));
    id result = [self invoke:method arguments:arguments];
    method_setImplementation(sdkMethod, recording);
    XCTAssertTrue(raised, @"%@ never reached %@", method, NSStringFromSelector(selector));
    return result;
}

- (void)testLogSignal_SDKRaises_answersAFlutterErrorWithTheException {
    NSString *marker = [self uniqueName:@"signal"];

    id result = [self invoke:@"logSignal" arguments:@{@"data": @{@"k": marker}, @"loglevel": [NSNull null]} whileSDKRaisesIn:@selector(logSignal:) forArgumentContaining:marker];

    XCTAssertTrue([result isKindOfClass:[FlutterError class]], @"got %@", [result class]);
    XCTAssertEqualObjects(((FlutterError *)result).code, @"TestSDKException");
    XCTAssertEqualObjects(((FlutterError *)result).message, @"raised inside logSignal:");
    XCTAssertTrue([((FlutterError *)result).details isKindOfClass:[NSString class]]);
}

- (void)testFocusChanged_SDKRaises_logsTheExceptionAndAnswersNil {
    NSString *widget = [self uniqueName:@"field"];

    id result = [self invoke:@"focuschanged" arguments:@{@"widgetId": widget, @"focused": @"true"} whileSDKRaisesIn:@selector(logJSONMessagePayloadStr:) forArgumentContaining:widget];

    XCTAssertNil(result, @"focuschanged catches the exception itself");
}

@end
