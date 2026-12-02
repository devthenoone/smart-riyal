package com.smartriyal.budget;

import android.Manifest;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.provider.Telephony;
import android.telephony.SmsMessage;
import androidx.core.content.ContextCompat;

import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.CapacitorPlugin;
import com.getcapacitor.annotation.Permission;
import com.getcapacitor.annotation.PermissionCallback;

/**
 * SmsPlugin — Capacitor plugin that listens for incoming SMS in real-time.
 *
 * When an SMS arrives, it fires the "smsReceived" event to the web layer
 * which then calls /users/{id}/sms/parse to auto-create an expense.
 *
 * Registered as "SmsPlugin" — callable via:
 *   Capacitor.Plugins.SmsPlugin.requestPermission()
 *   Capacitor.Plugins.SmsPlugin.startListening()
 *   Capacitor.Plugins.SmsPlugin.addListener('smsReceived', handler)
 */
@CapacitorPlugin(
    name = "SmsPlugin",
    permissions = {
        @Permission(strings = { Manifest.permission.RECEIVE_SMS }, alias = "receiveSms"),
        @Permission(strings = { Manifest.permission.READ_SMS },    alias = "readSms"),
    }
)
public class SmsPlugin extends Plugin {

    private BroadcastReceiver smsReceiver;
    private boolean isListening = false;

    // ── Permission request ──────────────────────────────────────────────────

    @PluginMethod
    public void requestPermission(PluginCall call) {
        if (hasPermissions()) {
            JSObject ret = new JSObject();
            ret.put("granted", true);
            call.resolve(ret);
        } else {
            requestAllPermissions(call, "onPermissionResult");
        }
    }

    @PermissionCallback
    private void onPermissionResult(PluginCall call) {
        boolean granted = hasPermissions();
        JSObject ret = new JSObject();
        ret.put("granted", granted);
        if (granted) {
            call.resolve(ret);
        } else {
            call.reject("SMS permission denied. Please grant it in Settings → Apps → Smart Riyal → Permissions.");
        }
    }

    private boolean hasPermissions() {
        Context ctx = getContext();
        return ContextCompat.checkSelfPermission(ctx, Manifest.permission.RECEIVE_SMS) == PackageManager.PERMISSION_GRANTED
            && ContextCompat.checkSelfPermission(ctx, Manifest.permission.READ_SMS)    == PackageManager.PERMISSION_GRANTED;
    }

    // ── Start / Stop listening ──────────────────────────────────────────────

    @PluginMethod
    public void startListening(PluginCall call) {
        if (!hasPermissions()) {
            call.reject("SMS permission not granted. Call requestPermission() first.");
            return;
        }
        if (isListening) {
            JSObject ret = new JSObject();
            ret.put("listening", true);
            call.resolve(ret);
            return;
        }

        smsReceiver = new BroadcastReceiver() {
            @Override
            public void onReceive(Context context, Intent intent) {
                if (!Telephony.Sms.Intents.SMS_RECEIVED_ACTION.equals(intent.getAction())) return;

                SmsMessage[] messages = Telephony.Sms.Intents.getMessagesFromIntent(intent);
                if (messages == null || messages.length == 0) return;

                // Combine all parts (multipart SMS)
                StringBuilder body = new StringBuilder();
                String sender = messages[0].getDisplayOriginatingAddress();
                for (SmsMessage msg : messages) {
                    body.append(msg.getDisplayMessageBody());
                }

                String smsText = body.toString().trim();
                if (smsText.isEmpty()) return;

                // Notify the web layer
                JSObject event = new JSObject();
                event.put("text",   smsText);
                event.put("sender", sender != null ? sender : "");
                notifyListeners("smsReceived", event, true);
            }
        };

        IntentFilter filter = new IntentFilter(Telephony.Sms.Intents.SMS_RECEIVED_ACTION);
        filter.setPriority(Integer.MAX_VALUE);  // highest priority — read before stock SMS app
        getContext().registerReceiver(smsReceiver, filter);
        isListening = true;

        JSObject ret = new JSObject();
        ret.put("listening", true);
        call.resolve(ret);
    }

    @PluginMethod
    public void stopListening(PluginCall call) {
        if (isListening && smsReceiver != null) {
            try {
                getContext().unregisterReceiver(smsReceiver);
            } catch (Exception ignored) {}
            smsReceiver = null;
            isListening = false;
        }
        JSObject ret = new JSObject();
        ret.put("listening", false);
        call.resolve(ret);
    }

    @PluginMethod
    public void isListening(PluginCall call) {
        JSObject ret = new JSObject();
        ret.put("listening", isListening);
        call.resolve(ret);
    }

    // Cleanup when app is destroyed
    @Override
    protected void handleOnDestroy() {
        if (isListening && smsReceiver != null) {
            try {
                getContext().unregisterReceiver(smsReceiver);
            } catch (Exception ignored) {}
            smsReceiver = null;
            isListening = false;
        }
    }
}
