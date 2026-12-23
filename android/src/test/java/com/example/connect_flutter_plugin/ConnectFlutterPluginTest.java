package com.example.connect_flutter_plugin;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertSame;
import static org.junit.Assert.assertTrue;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.ArgumentMatchers.isNull;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.timeout;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.robolectric.Shadows.shadowOf;

import android.app.Activity;
import android.os.Build;
import android.view.View;

import com.acoustic.connect.android.connectmod.Connect;
import com.acoustic.connect.android.connectmod.model.Identification;
import com.ibm.eo.EOCore;
import com.ibm.eo.EOLifecycleObject;
import com.ibm.eo.model.EOMonitoringLevel;
import com.ibm.eo.util.JsonUtil;
import com.tl.uic.TLFCache;
import com.tl.uic.TealeafEOLifecycleObject;
import com.tl.uic.model.ClientMessageHeader;
import com.tl.uic.model.Gesture;
import com.tl.uic.model.GestureControl;
import com.tl.uic.model.IdType;
import com.tl.uic.model.ScreenviewType;
import com.tl.uic.model.kotlin.TLFPerformanceNavigationType;
import com.tl.uic.util.LayoutUtil;
import com.tl.uic.util.ValueUtil;

import org.json.JSONObject;
import org.junit.After;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.mockito.ArgumentCaptor;
import org.mockito.MockedStatic;
import org.mockito.Mockito;
import org.robolectric.Robolectric;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.annotation.Config;

import java.lang.reflect.Field;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.TimeUnit;

import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel.Result;

// Robolectric because the handler reaches Android classes that the android.jar stubs do not
// implement: TextUtils, org.json, Build and an Activity's view tree for focusChanged.
@RunWith(RobolectricTestRunner.class)
@Config(sdk = 35)
public class ConnectFlutterPluginTest {
    private static final String NO_ARGS = "501: arguments is null";
    private static final String INVOKE_EXCEPTION = "502: Exception in request: ";
    private static final String INVALID_ARGS = "503: invalid arguments";

    private Connect connect;
    private MockedStatic<EOCore> eoCore;
    private MockedStatic<TealeafEOLifecycleObject> lifecycle;
    private MockedStatic<LayoutUtil> layoutUtil;
    private MockedStatic<ValueUtil> valueUtil;
    private TealeafEOLifecycleObject tealeafLifecycle;
    private ConnectFlutterPlugin plugin;
    private Result result;

    @Before
    public void setUp() throws Exception {
        connect = mock(Connect.class);
        setConnectInstance(connect);
        assertSame(connect, Connect.INSTANCE);

        eoCore = Mockito.mockStatic(EOCore.class);
        lifecycle = Mockito.mockStatic(TealeafEOLifecycleObject.class);
        layoutUtil = Mockito.mockStatic(LayoutUtil.class);
        valueUtil = Mockito.mockStatic(ValueUtil.class);
        tealeafLifecycle = mock(TealeafEOLifecycleObject.class);
        lifecycle.when(TealeafEOLifecycleObject::getInstance).thenReturn(tealeafLifecycle);

        plugin = new ConnectFlutterPlugin();
        result = mock(Result.class);
    }

    // Connect is a Kotlin object: the plugin reaches it through the static final field INSTANCE,
    // which reflection cannot set, so the test writes the mock into the field directly.
    private static void setConnectInstance(Connect instance) throws Exception {
        // sun.misc.Unsafe through reflection: the unit tests compile against android.jar, which lacks it.
        final Class<?> unsafeClass = Class.forName("sun.misc.Unsafe");
        final Field unsafeField = unsafeClass.getDeclaredField("theUnsafe");
        unsafeField.setAccessible(true);
        final Object unsafe = unsafeField.get(null);
        final Field field = Connect.class.getDeclaredField("INSTANCE");
        final Object base = unsafeClass.getMethod("staticFieldBase", Field.class).invoke(unsafe, field);
        final long offset = (long) unsafeClass.getMethod("staticFieldOffset", Field.class).invoke(unsafe, field);
        unsafeClass.getMethod("putObjectVolatile", Object.class, long.class, Object.class)
                .invoke(unsafe, base, offset, instance);
    }

    @After
    public void tearDown() throws Exception {
        try {
            stopBackgroundWork();
        } finally {
            valueUtil.close();
            layoutUtil.close();
            lifecycle.close();
            eoCore.close();
        }
    }

    // A screenview's screenshot task posts to the main looper 500 ms later; left running, a later
    // test's activity setup runs it and throws.
    private void stopBackgroundWork() throws Exception {
        final Field field = ConnectFlutterPlugin.class.getDeclaredField("_executorPool");
        field.setAccessible(true);
        final ExecutorService executor = (ExecutorService) field.get(plugin);
        if (executor != null) {
            executor.shutdownNow();
            assertTrue("plugin background work did not stop", executor.awaitTermination(5, TimeUnit.SECONDS));
        }
    }

    private void call(String method, Object args) {
        plugin.onMethodCall(new MethodCall(method, args), result);
    }

    private Activity attachActivity() {
        final Activity activity = Robolectric.buildActivity(Activity.class).setup().get();
        final ActivityPluginBinding binding = mock(ActivityPluginBinding.class);
        when(binding.getActivity()).thenReturn(activity);
        plugin.onAttachedToActivity(binding);
        Mockito.reset(connect);
        return activity;
    }

    private static Map<String, Object> map(Object... keyValues) {
        final HashMap<String, Object> map = new HashMap<>();
        for (int i = 0; i < keyValues.length; i += 2) {
            map.put((String) keyValues[i], keyValues[i + 1]);
        }
        return map;
    }

    @Test
    public void unknownMethod_isNotImplemented() {
        call("noSuchMethod", map("key", "value"));

        verify(result).notImplemented();
        verifyNoInteractions(connect);
    }

    @Test
    public void getPlatformVersion_returnsAndroidRelease() {
        call("getPlatformVersion", null);

        verify(result).success("Android " + Build.VERSION.RELEASE);
    }

    @Test
    public void methodCall_requestsNoPermission() {
        final Activity activity = attachActivity();

        call("getPlatformVersion", null);

        assertNull(shadowOf(activity).getLastRequestedPermission());
    }

    @Test
    public void getConnectVersion_returnsSdkVersion() {
        call("getConnectVersion", null);

        verify(result).success(Connect.VERSION);
    }

    @Test
    public void getConnectSessionId_returnsCurrentSessionId() {
        when(connect.getCurrentSessionId()).thenReturn("session-1");

        call("getConnectSessionId", null);

        verify(result).success("session-1");
    }

    @Test
    public void getConnectSessionId_withTurkishDefaultLocale_returnsCurrentSessionId() {
        final Locale defaultLocale = Locale.getDefault();
        Locale.setDefault(Locale.forLanguageTag("tr-TR"));
        try {
            when(connect.getCurrentSessionId()).thenReturn("session-1");

            call("getConnectSessionId", null);

            verify(result).success("session-1");
        } finally {
            Locale.setDefault(defaultLocale);
        }
    }

    @Test
    public void getPluginVersion_returnsDeprecatedError() {
        call("getPluginVersion", null);

        verify(result).error(eq("deprecated error"), eq("getpluginversion no longer supported in native"), any());
    }

    @Test
    public void onTap_returnsDeprecatedError() {
        call("onTap", map("x", 1.0));

        verify(result).error(eq("deprecated error"), eq("ontap no longer supported"), any());
    }

    @Test
    public void getAppKey_returnsConfiguredKey() {
        eoCore.when(() -> EOCore.getConfigItemString(Connect.TLF_APP_KEY, tealeafLifecycle)).thenReturn("app-key");

        call("getAppKey", null);

        verify(result).success("app-key");
    }

    @Test
    public void getGlobalConfiguration_returnsLayoutAndImageSetting() throws Exception {
        final JSONObject layout = new JSONObject().put("ScreenChange", true);
        layoutUtil.when(() -> LayoutUtil.getLayoutInfo("")).thenReturn(layout);
        eoCore.when(() -> EOCore.getConfigItemBoolean("GetImageDataOnScreenLayout", tealeafLifecycle)).thenReturn(true);

        call("getGlobalConfiguration", null);

        final ArgumentCaptor<String> json = ArgumentCaptor.forClass(String.class);
        verify(result).success(json.capture());
        final JSONObject config = new JSONObject(json.getValue());
        assertTrue(config.getJSONObject("GlobalScreenSettings").getBoolean("ScreenChange"));
        assertTrue(config.getJSONObject("ConnectBasicConfig").getBoolean("GetImageDataOnScreenLayout"));
    }

    @Test
    public void setenv_succeeds() {
        call("setenv", map("screenw", 400, "screenh", 800));

        verify(result).success(null);
        verifyNoInteractions(connect);
    }

    @Test
    public void pointerEvent_succeeds() {
        call("pointerEvent", map("position", map("dx", 1.0, "dy", 2.0)));

        verify(result).success(null);
        verifyNoInteractions(connect);
    }

    @Test
    public void gesture_withoutActivity_succeedsWithoutLogging() {
        call("gesture", map("tlType", "tap"));

        verify(result).success(null);
        verifyNoInteractions(connect);
    }

    @Test
    public void gesture_postsTheCurrentPageAsTouchedOn() throws Exception {
        final Activity activity = attachActivity();
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(true);
        when(connect.getCurrentLogicalPageName()).thenReturn("Gestures");
        final Map<String, Object> data = map(
                "pointer1", map("dx", 10.0, "dy", 20.0, "ts", "1"),
                "pointer2", map("dx", 30.0, "dy", 20.0, "ts", "2"),
                "velocity", map("dx", 1.0, "dy", 0.0),
                "direction", "right");

        try (MockedStatic<TLFCache> cache = Mockito.mockStatic(TLFCache.class)) {
            plugin.logGestureEvent(activity, "swipe", map("id", "id", "target", "target", "data", data), 0);

            final ArgumentCaptor<Gesture> gesture = ArgumentCaptor.forClass(Gesture.class);
            cache.verify(() -> TLFCache.addMessage(gesture.capture()));
            assertEquals("Gestures", gesture.getValue().getTouchedOnLogicalPageName());
        }
    }

    @Test
    public void gesture_tapTakesItsOwnUpEventNotTheLatestPointerEvent() throws Exception {
        final Activity activity = attachActivity();
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(true);
        when(connect.getPixelDensity()).thenReturn(1f);
        call("pointerEvent", pointer("MOVE", 300.0, 600.0, "2000"));
        final Map<String, Object> up = pointer("UP", 40.0, 80.0, "1000");

        try (MockedStatic<TLFCache> cache = Mockito.mockStatic(TLFCache.class)) {
            plugin.logGestureEvent(activity, "tap", map("id", "id", "target", "target", "pointerEvent", up), 0);

            final ArgumentCaptor<Gesture> captor = ArgumentCaptor.forClass(Gesture.class);
            cache.verify(() -> TLFCache.addMessage(captor.capture()));
            final Gesture gesture = captor.getValue();
            assertEquals("ACTION_UP", gesture.getEventInfo().getType());
            assertEquals(40, gesture.getTouches()[0][0].getPosition().getX());
            assertEquals(80, gesture.getTouches()[0][0].getPosition().getY());
        }
    }

    private static Map<String, Object> pointer(String action, double dx, double dy, String timestamp) {
        return map("action", action, "position", map("dx", dx, "dy", dy), "pressure", 1.0, "kind", 0,
                "timestamp", timestamp);
    }

    @Test
    public void semanticsIdentifier_readsANonEmptyAccessibilityId() {
        assertEquals("btn_x", ConnectFlutterPlugin.semanticsIdentifier(map("accessibility", map("id", "btn_x"))));
        assertNull(ConnectFlutterPlugin.semanticsIdentifier(null));
        assertNull(ConnectFlutterPlugin.semanticsIdentifier(map("pointer1", map("dx", 1.0))));
        assertNull(ConnectFlutterPlugin.semanticsIdentifier(map("accessibility", map("id", ""))));
        assertNull(ConnectFlutterPlugin.semanticsIdentifier(map("accessibility", map("id", 3))));
    }

    @Test
    public void tapWithSemanticsIdentifier_namesTheControlAndLogsAClick() throws Exception {
        final Activity activity = attachActivity();
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(true);
        call("pointerEvent", map("action", "UP", "position", map("dx", 10.0, "dy", 20.0),
                "pressure", 0.0, "kind", 0, "timestamp", "1000"));

        final ArgumentCaptor<ClientMessageHeader> logged = ArgumentCaptor.forClass(ClientMessageHeader.class);
        try (MockedStatic<TLFCache> cache = Mockito.mockStatic(TLFCache.class)) {
            plugin.logGestureEvent(activity, "tap", map("id", "/RW/V/RV/MQ/Connect", "target", "TextSpan",
                    "data", map("accessibility", map("id", "btn_x"))), 1);
            plugin.logGestureEvent(activity, "tap", map("id", "/RW/V/RV/MQ/Connect", "target", "TextSpan",
                    "data", null), 1);
            plugin.logGestureEvent(activity, "doubletap", map("id", "/RW/V/RV/MQ/Connect", "target", "TextSpan",
                    "data", map("accessibility", map("id", "btn_y"))), 1);
            cache.verify(() -> TLFCache.addMessage(logged.capture()), Mockito.times(3));
        }

        verify(connect, Mockito.times(1)).logEvent(any(View.class), anyString(), anyString());
        verify(connect).logEvent(any(View.class), eq("click"), eq("btn_x"));
        final GestureControl tagged = ((Gesture) logged.getAllValues().get(0)).getTouches()[0][0].getGestureControl();
        final GestureControl untagged = ((Gesture) logged.getAllValues().get(1)).getTouches()[0][0].getGestureControl();
        assertEquals("btn_x", tagged.getId());
        assertEquals(IdType.ID, tagged.getIdType());
        assertEquals("/RW/V/RV/MQ/Connect", untagged.getId());
        assertEquals(IdType.XPATH, untagged.getIdType());
    }

    @Test
    public void screenview_withoutActivity_succeedsWithoutLogging() {
        call("screenview", map("tlType", "LOAD", "logicalPageName", "Home"));

        verify(result).success(true);
        verifyNoInteractions(connect);
    }

    @Test
    public void screenview_loadsWithTheReferrerSent() {
        final Activity activity = attachActivity();

        call("screenview", map("tlType", "LOAD", "logicalPageName", "Catalog", "referrer", "Screen Views",
                "layoutParameters", new ArrayList<>()));

        verify(connect, timeout(5000)).logScreenview(activity, "Catalog", ScreenviewType.LOAD, "Screen Views");
        verify(result).success(true);
    }

    @Test
    public void screenview_withoutName_loadsWithAnEmptyNameForTheSdkToName() {
        final Activity activity = attachActivity();

        call("screenview", map("tlType", "LOAD", "logicalPageName", null, "referrer", "Screen View Diagnostics",
                "layoutParameters", new ArrayList<>()));

        verify(connect, timeout(5000)).logScreenview(activity, "", ScreenviewType.LOAD, "Screen View Diagnostics");
        verify(result).success(true);
    }

    @Test
    public void screenview_withoutReferrer_loadsWithTheLastPageLogged() {
        final Activity activity = attachActivity();

        call("screenview", map("tlType", "LOAD", "logicalPageName", "Catalog",
                "layoutParameters", new ArrayList<>()));

        verify(connect, timeout(5000)).logScreenview(activity, "Catalog", ScreenviewType.LOAD, "");
        verify(result).success(true);
    }

    @Test
    public void logScreenViewContextUnLoad_logsUnloadWithReferrer() {
        call("logScreenViewContextUnLoad", map("name", "Home", "referrer", "Start"));

        verify(connect).logScreenview(isNull(), eq("Home"), eq(ScreenviewType.UNLOAD), eq("Start"));
        verify(result).success(true);
    }

    @Test
    public void logScreenViewContextUnLoad_withoutName_usesCurrentPage() {
        when(connect.getCurrentLogicalPageName()).thenReturn("Current");

        call("logScreenViewContextUnLoad", map("name", "null", "referrer", "Start"));

        verify(connect).logScreenview(isNull(), eq("Current"), eq(ScreenviewType.UNLOAD), eq("Start"));
        verify(result).success(true);
    }

    @Test
    public void logScreenLayout_setsPageAndResumes() {
        call("logScreenLayout", map("tlType", "LOAD", "name", "Home"));

        verify(connect).setCurrentLogicalPageName("Home");
        verify(connect).resumeConnect(null, "Home");
        verify(result).success(true);
    }

    @Test
    public void exception_fromFlutter_logsExceptionEvent() {
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(true);

        call("exception", map("name", "Widget", "message", "boom", "stacktrace", "trace"));

        verify(connect).logExceptionEvent("Widget", "boom", "trace", false);
        verify(result).success(null);
    }

    @Test
    public void exception_handledTrue_logsAsHandled() {
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(true);

        call("exception", map("name", "Widget", "message", "boom", "stacktrace", "trace", "handled", true));

        verify(connect).logExceptionEvent("Widget", "boom", "trace", false);
        verify(result).success(null);
    }

    @Test
    public void exception_handledFalse_logsAsUnhandled() {
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(true);

        call("exception", map("name", "Widget", "message", "boom", "stacktrace", "trace", "handled", false));

        verify(connect).logExceptionEvent("Widget", "boom", "trace", true);
        verify(result).success(null);
    }

    @Test
    public void exception_withAppData_logsExceptionWithData() {
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(true);
        final HashMap<String, String> appData = new HashMap<>();
        appData.put("custom", "value");

        call("exception", map("name", "Widget", "message", "boom", "stacktrace", "trace",
                "handled", true, "nativecode", "0", "appdata", appData));

        verify(connect).logException(argThat(t -> "boom".equals(t.getMessage())),
                argThat(d -> "value".equals(d.get("custom")) && "Widget".equals(d.get("widgetclass"))
                        && "trace".equals(d.get("stacktrace"))),
                eq(false));
        verify(result).success(null);
    }

    @Test
    public void exception_fromNativeCode_logsNativeDetails() {
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(true);

        call("exception", map("name", "Widget", "message", "boom", "stacktrace", "trace",
                "nativecode", "42", "nativemessage", "native boom", "nativestacktrace", "native trace"));

        verify(connect).logException(argThat(t -> "boom".equals(t.getMessage())),
                argThat(d -> "42".equals(d.get("nativecode")) && "native boom".equals(d.get("nativemessage"))
                        && "native trace".equals(d.get("nativestacktrace"))),
                eq(false));
        verify(result).success(null);
    }

    @Test
    public void exception_whenPostingIsOff_logsNothing() {
        eoCore.when(() -> EOCore.canPostMessage(anyInt())).thenReturn(false);

        call("exception", map("name", "Widget", "message", "boom", "stacktrace", "trace"));

        verifyNoInteractions(connect);
        verify(result).success(null);
    }

    @Test
    public void customEvent_logsNameDataAndLevel() {
        final HashMap<String, String> data = new HashMap<>();
        data.put("k", "v");

        call("customevent", map("eventname", "Purchase", "data", data, "loglevel", 3));

        verify(connect).logCustomEvent("Purchase", data, 3);
        verify(result).success(null);
    }

    @Test
    public void customEvent_postsBoolAndNumberValuesAsText() {
        final HashMap<String, Object> data = new HashMap<>();
        data.put("tier", "pro");
        data.put("isTrial", false);
        data.put("seats", 2);
        data.put("note", null);

        call("customevent", map("eventname", "demoCustomEvent", "data", data, "loglevel", 1));

        final HashMap<String, String> posted = new HashMap<>();
        posted.put("tier", "pro");
        posted.put("isTrial", "false");
        posted.put("seats", "2");
        posted.put("note", null);
        verify(connect).logCustomEvent("demoCustomEvent", posted, 1);
        verify(result).success(null);
    }

    @Test
    public void customEvent_withoutLevel_usesDefaultLevel() {
        eoCore.when(EOCore::getDefaultLogLevel).thenReturn(5);

        call("customevent", map("eventname", "Purchase", "data", new HashMap<String, String>()));

        verify(connect).logCustomEvent(eq("Purchase"), any(), eq(5));
        verify(result).success(null);
    }

    @Test
    public void logSignal_logsDataAndLevel() {
        final HashMap<String, Object> data = new HashMap<>();
        data.put("signalType", "addToCart");

        call("logSignal", map("data", data, "loglevel", 2));

        verify(connect).logSignal(data, 2);
        verify(result).success(null);
    }

    @Test
    public void logSignal_keepsNestedMapsAndLists() throws Exception {
        final HashMap<String, Object> cart = new HashMap<>(map("items", 3, "total", 24.99, "coupon", null));
        final ArrayList<Object> audience = new ArrayList<>(List.of(
                map("name", "Account Name", "value", "Acme Corp"), map("name", "Account ID", "value", "4815162342")));
        final HashMap<String, Object> data = new HashMap<>(map("cart", cart, "audience", audience,
                "signalType", "pageview"));

        call("logSignal", map("data", data));

        final ArgumentCaptor<HashMap<String, Object>> sent = ArgumentCaptor.forClass(HashMap.class);
        verify(connect).logSignal(sent.capture(), anyInt());
        final JSONObject posted = JsonUtil.getHashValues(sent.getValue());
        assertEquals("pageview", posted.getString("signalType"));
        assertEquals(3, posted.getJSONObject("cart").get("items"));
        assertEquals(24.99, posted.getJSONObject("cart").get("total"));
        assertSame(JSONObject.NULL, posted.getJSONObject("cart").opt("coupon"));
        assertEquals("4815162342", posted.getJSONArray("audience").getJSONObject(1).getString("value"));
    }

    @Test
    public void logIdentity_logsThroughTheNativeIdentityApi() {
        final HashMap<String, String> parameters = new HashMap<>();
        parameters.put("registrationMethod", "google");
        when(connect.logIdentificationEvent(anyString(), anyString(), anyString(), anyString(), any()))
                .thenReturn(true);

        call("logIdentity", map("identifierName", "email", "identifierValue", "jane@example.com",
                "signalType", "accountRegistered", "url", "app://signup",
                "additionalParameters", parameters));

        verify(connect).logIdentificationEvent("email", "jane@example.com", "app://signup",
                "accountRegistered", parameters);
        verify(result).success(true);
    }

    @Test
    public void logIdentity_returnsFalseWhenTheNativeSdkDoesNotLogIt() {
        when(connect.logIdentificationEvent(anyString(), anyString(), anyString(), anyString(), any()))
                .thenReturn(false);

        call("logIdentity", map("identifierName", "email", "identifierValue", "jane@example.com",
                "signalType", "loggedIn", "url", "", "additionalParameters", new HashMap<String, String>()));

        verify(result).success(false);
    }

    @Test
    public void logIdentity_withoutUrlOrParameters_passesTheNativeDefaultUrlAndNoParameters() {
        call("logIdentity", map("identifierName", "email", "identifierValue", "jane@example.com",
                "signalType", "loggedIn"));

        verify(connect).logIdentificationEvent("email", "jane@example.com", Identification.DEFAULT_URL, "loggedIn",
                new HashMap<String, String>());
        verify(result).success(false);
    }

    @Test
    public void logIdentity_withoutUrl_takesTheUrlEntryOfTheParameters() {
        call("logIdentity", map("identifierName", "email", "identifierValue", "jane@example.com",
                "signalType", "loggedIn",
                "additionalParameters", map("loginMethod", "sso", "url", "app://login")));

        final HashMap<String, String> rest = new HashMap<>();
        rest.put("loginMethod", "sso");
        verify(connect).logIdentificationEvent("email", "jane@example.com", "app://login", "loggedIn",
                rest);
    }

    @Test
    public void logIdentity_withUrl_keepsTheUrlArgument() {
        final HashMap<String, String> parameters = new HashMap<>();
        parameters.put("loginMethod", "sso");
        parameters.put("url", "app://other");

        call("logIdentity", map("identifierName", "email", "identifierValue", "jane@example.com",
                "signalType", "loggedIn", "url", "app://login", "additionalParameters", parameters));

        verify(connect).logIdentificationEvent("email", "jane@example.com", "app://login", "loggedIn",
                parameters);
    }

    @Test
    public void logIdentity_withBlankOrMissingFields_returnsInvalidArgumentsWithoutLogging() {
        final Map<?, ?>[] invalid = {
                map("identifierName", "", "identifierValue", "jane@example.com", "signalType", "loggedIn"),
                map("identifierName", "  ", "identifierValue", "jane@example.com", "signalType", "loggedIn"),
                map("identifierName", "email", "identifierValue", " ", "signalType", "loggedIn"),
                map("identifierName", "email", "signalType", "loggedIn"),
                map("identifierName", "email", "identifierValue", "jane@example.com"),
                map("identifierName", 7, "identifierValue", "jane@example.com", "signalType", "loggedIn"),
                map("identifierName", "email", "identifierValue", "jane@example.com", "signalType", "loggedIn",
                        "url", 5),
                map("identifierName", "email", "identifierValue", "jane@example.com", "signalType", "loggedIn",
                        "additionalParameters", "loginMethod=email"),
                map("identifierName", "email", "identifierValue", "jane@example.com", "signalType", "loggedIn",
                        "additionalParameters", map("loginMethod", 1)),
        };

        for (Map<?, ?> args : invalid) {
            final Result identityResult = mock(Result.class);
            plugin.onMethodCall(new MethodCall("logIdentity", args), identityResult);

            try {
                verify(identityResult).error(eq(INVALID_ARGS), anyString(), isNull());
                verify(identityResult, never()).success(any());
            } catch (AssertionError e) {
                throw new AssertionError(args + ": " + e.getMessage(), e);
            }
        }
        verifyNoInteractions(connect);
    }

    @Test
    public void logIdentity_namesEveryInvalidField() {
        call("logIdentity", map("identifierName", "", "identifierValue", "", "signalType", "loggedIn"));

        verify(result).error(INVALID_ARGS,
                "identifierName must be a non-empty string; identifierValue must be a non-empty string", null);
    }

    @Test
    public void logIdentity_whenTheNativeSdkThrows_returnsInvokeException() {
        when(connect.logIdentificationEvent(anyString(), anyString(), anyString(), anyString(), any()))
                .thenThrow(new IllegalStateException("not initialized"));

        call("logIdentity", map("identifierName", "email", "identifierValue", "jane@example.com",
                "signalType", "loggedIn"));

        verify(result).error(eq(INVOKE_EXCEPTION + "logidentity"), eq("not initialized"), anyString());
    }

    @Test
    public void connection_logsParsedConnection() {
        call("connection", map("url", "https://example.com", "statusCode", "200",
                "responseDataSize", "512", "initTime", "1000", "loadTime", "250"));

        verify(connect).logConnection(argThat((com.tl.uic.model.Connection c) ->
                "https://example.com".equals(c.getUrl()) && c.getStatusCode() == 200
                        && c.getResponseDataSize() == 512L && c.getInitTime() == 1000L && c.getLoadTime() == 250L));
        verify(result).success(null);
    }

    @Test
    public void connection_withBadArguments_returnsInvokeException() {
        call("connection", map("url", "https://example.com"));

        verify(result).error(eq(INVOKE_EXCEPTION + "connection"), any(), anyString());
        verify(connect, never()).logConnection(any(com.tl.uic.model.Connection.class));
    }

    @Test
    public void maskText_returnsMaskedValue() {
        valueUtil.when(() -> ValueUtil.maskValue("Login", "secret")).thenReturn("xxxxxx");

        call("maskText", map("text", "secret", "page", "Login"));

        verify(result).success("xxxxxx");
    }

    @Test
    public void focusChanged_logsFocusInOnTheViewAtThePoint() {
        attachActivity();

        call("focuschanged", map("x", "1.0", "y", "1.0", "focused", "true"));

        verify(connect).logEvent(any(View.class), eq(Connect.TLF_ON_FOCUS_CHANGE_IN));
        verify(result).success(null);
    }

    @Test
    public void focusChanged_logsFocusOut() {
        attachActivity();

        call("focuschanged", map("x", "1.0", "y", "1.0", "focused", "false"));

        verify(connect).logEvent(any(View.class), eq(Connect.TLF_ON_FOCUS_CHANGE_OUT));
        verify(result).success(null);
    }

    @Test
    public void logPerformanceEvent_logsParsedTimings() {
        when(connect.logPerformanceEvent(anyInt(), any(TLFPerformanceNavigationType.class),
                Mockito.anyLong(), Mockito.anyLong(), Mockito.anyLong(), Mockito.anyLong(),
                Mockito.anyLong(), Mockito.anyLong(), Mockito.anyLong(), Mockito.anyLong())).thenReturn(true);

        call("logPerformanceEvent", map("navigationType", "1", "redirectCount", "2",
                "navigationStart", "3", "unloadEventStart", "4", "unloadEventEnd", "5",
                "redirectStart", "6", "redirectEnd", "7", "loadEventStart", "8", "loadEventEnd", "9"));

        verify(connect).logPerformanceEvent(eq(EOMonitoringLevel.kEOMonitoringLevelInfo.getValue()),
                eq(TLFPerformanceNavigationType.RELOAD),
                eq(2L), eq(3L), eq(4L), eq(5L), eq(6L), eq(7L), eq(8L), eq(9L));
        verify(result).success(true);
    }

    @Test
    public void getBooleanConfigItemForKey_returnsConfigValue() {
        final EOLifecycleObject module = mock(EOLifecycleObject.class);
        eoCore.when(() -> EOCore.getLifecycleObject("Connect")).thenReturn(module);
        eoCore.when(() -> EOCore.getConfigItemBoolean("Flag", module)).thenReturn(true);

        call("getBooleanConfigItemForKey", map("key", "Flag", "moduleName", "Connect"));

        verify(result).success(true);
    }

    @Test
    public void getStringItemForKey_returnsConfigValue() {
        final EOLifecycleObject module = mock(EOLifecycleObject.class);
        eoCore.when(() -> EOCore.getLifecycleObject("Connect")).thenReturn(module);
        eoCore.when(() -> EOCore.getConfigItemString("Name", module)).thenReturn("value");

        call("getStringItemForKey", map("key", "Name", "theDefault", "fallback", "moduleName", "Connect"));

        verify(result).success("value");
    }

    @Test
    public void getStringItemForKey_whenEmpty_returnsDefault() {
        eoCore.when(() -> EOCore.getConfigItemString(eq("Name"), any())).thenReturn("");

        call("getStringItemForKey", map("key", "Name", "theDefault", "fallback", "moduleName", "Connect"));

        verify(result).success("fallback");
    }

    @Test
    public void getNumberItemForKey_returnsConfigValue() {
        final EOLifecycleObject module = mock(EOLifecycleObject.class);
        eoCore.when(() -> EOCore.getLifecycleObject("Connect")).thenReturn(module);
        eoCore.when(() -> EOCore.getConfigItemInt("Count", module)).thenReturn(7);

        call("getNumberItemForKey", map("key", "Count", "theDefault", 3, "moduleName", "Connect"));

        verify(result).success(7);
    }

    @Test
    public void getNumberItemForKey_whenMissing_returnsDefault() {
        eoCore.when(() -> EOCore.getConfigItemInt(eq("Count"), any())).thenReturn(-1);

        call("getNumberItemForKey", map("key", "Count", "theDefault", 3, "moduleName", "Connect"));

        verify(result).success(3);
    }

    @Test
    public void setConfigItemForKey_updatesConfigForEveryType() {
        final EOLifecycleObject module = mock(EOLifecycleObject.class);
        eoCore.when(() -> EOCore.getLifecycleObject("Connect")).thenReturn(module);
        eoCore.when(() -> EOCore.updateConfig(anyString(), anyString(), eq(module))).thenReturn(true);

        call("setBooleanConfigItemForKey", map("key", "Flag", "value", true, "moduleName", "Connect"));
        call("setStringItemForKey", map("key", "Name", "value", "text", "moduleName", "Connect"));
        call("setNumberItemForKey", map("key", "Count", "value", 4, "moduleName", "Connect"));

        eoCore.verify(() -> EOCore.updateConfig("Flag", "true", module));
        eoCore.verify(() -> EOCore.updateConfig("Name", "text", module));
        eoCore.verify(() -> EOCore.updateConfig("Count", "4", module));
        verify(result, Mockito.times(3)).success(true);
    }

    @Test
    public void methodsThatNeedArguments_returnNoArgsErrorWithoutArguments() {
        final String[] methods = {
                "setenv", "pointerEvent", "gesture", "logScreenViewContextUnLoad", "screenview",
                "logScreenLayout", "exception", "customevent", "logSignal", "logIdentity", "connection", "maskText",
                "focuschanged", "logPerformanceEvent", "getBooleanConfigItemForKey",
                "getStringItemForKey", "getNumberItemForKey", "setBooleanConfigItemForKey",
                "setStringItemForKey", "setNumberItemForKey",
        };

        for (String method : methods) {
            final Result methodResult = mock(Result.class);
            plugin.onMethodCall(new MethodCall(method, null), methodResult);

            try {
                verify(methodResult).error(eq(NO_ARGS), anyString(), anyString());
                verify(methodResult, never()).success(any());
            } catch (AssertionError e) {
                throw new AssertionError(method + ": " + e.getMessage(), e);
            }
        }
        verifyNoInteractions(connect);
    }
}
