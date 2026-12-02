package com.smartriyal.budget;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.provider.Telephony;
import android.telephony.SmsMessage;
import android.util.Log;

import org.json.JSONObject;

import java.io.OutputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.nio.charset.StandardCharsets;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * SmsBroadcastReceiver — fires when ANY SMS arrives, even if the app is closed.
 *
 * Registered in AndroidManifest.xml with:
 *   <receiver android:name=".SmsBroadcastReceiver"
 *             android:exported="true">
 *     <intent-filter android:priority="999">
 *       <action android:name="android.provider.Telephony.SMS_RECEIVED"/>
 *     </intent-filter>
 *   </receiver>
 *
 * Flow:
 *   1. Reads SMS text + sender
 *   2. Quick check: does it look like a bank debit?
 *   3. If yes → POST to backend /sms/inbound with stored sms_key
 *   4. Backend creates the expense entry
 *   5. App sees it next time it loads data
 */
public class SmsBroadcastReceiver extends BroadcastReceiver {

    private static final String TAG     = "SmartRiyal.SMS";
    private static final String PREFS   = "SmartRiyalPrefs";
    private static final String KEY_SMS_KEY    = "sms_key";
    private static final String KEY_SERVER_URL = "server_url";
    private static final String DEFAULT_URL    = "http://10.0.2.2:8000";  // emulator localhost

    // Quick bank keyword check before hitting the server
    private static final String BANK_PATTERN =
        "(?i)(QNB|CBQ|Masraf|QIB|QIIB|Doha Bank|Ahli Bank|Arab Bank|IBQ|Dukhan|HSBC|" +
        "debited|deducted|POS purchase|debit alert|spending|QAR.{0,10}debit)";

    @Override
    public void onReceive(Context context, Intent intent) {
        if (!Telephony.Sms.Intents.SMS_RECEIVED_ACTION.equals(intent.getAction())) return;

        SmsMessage[] messages = Telephony.Sms.Intents.getMessagesFromIntent(intent);
        if (messages == null || messages.length == 0) return;

        StringBuilder body = new StringBuilder();
        String sender = messages[0].getDisplayOriginatingAddress();
        for (SmsMessage msg : messages) {
            body.append(msg.getDisplayMessageBody());
        }

        String smsText = body.toString().trim();
        if (smsText.isEmpty()) return;

        // Quick filter — only pass obvious bank SMS to the server
        if (!Pattern.compile(BANK_PATTERN).matcher(smsText).find()) {
            Log.d(TAG, "Ignored non-bank SMS from " + sender);
            return;
        }

        // Read stored credentials
        SharedPreferences prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
        String smsKey   = prefs.getString(KEY_SMS_KEY, "");
        String serverUrl = prefs.getString(KEY_SERVER_URL, DEFAULT_URL);

        if (smsKey.isEmpty()) {
            Log.w(TAG, "SMS key not configured — skipping auto-entry");
            return;
        }

        // POST to backend on a background thread (required — can't do network on main thread)
        final String finalSms    = smsText;
        final String finalSender = sender != null ? sender : "";
        final String finalKey    = smsKey;
        final String finalUrl    = serverUrl + "/sms/inbound";

        new Thread(() -> {
            try {
                URL url = new URL(finalUrl);
                HttpURLConnection conn = (HttpURLConnection) url.openConnection();
                conn.setRequestMethod("POST");
                conn.setRequestProperty("Content-Type", "application/x-www-form-urlencoded");
                conn.setRequestProperty("X-SMS-Key", finalKey);
                conn.setDoOutput(true);
                conn.setConnectTimeout(10000);
                conn.setReadTimeout(10000);

                // Form-encode body (matches Twilio format)
                String body2 = "Body=" + java.net.URLEncoder.encode(finalSms, "UTF-8")
                             + "&From=" + java.net.URLEncoder.encode(finalSender, "UTF-8");
                byte[] postData = body2.getBytes(StandardCharsets.UTF_8);

                OutputStream os = conn.getOutputStream();
                os.write(postData);
                os.flush();

                int code = conn.getResponseCode();
                Log.d(TAG, "SMS posted to backend → HTTP " + code);
                conn.disconnect();
            } catch (Exception e) {
                Log.e(TAG, "Failed to post SMS to backend: " + e.getMessage());
            }
        }).start();
    }

    /**
     * Called from MainActivity after login to save credentials for background use.
     */
    public static void saveCredentials(Context context, String smsKey, String serverUrl) {
        SharedPreferences.Editor editor = context
            .getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit();
        editor.putString(KEY_SMS_KEY,    smsKey);
        editor.putString(KEY_SERVER_URL, serverUrl);
        editor.apply();
        Log.d(TAG, "SMS credentials saved (" + serverUrl + ")");
    }

    public static void clearCredentials(Context context) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().clear().apply();
    }
}
