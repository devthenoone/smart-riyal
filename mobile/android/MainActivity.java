package com.smartriyal.budget;

import android.os.Bundle;
import com.getcapacitor.BridgeActivity;

/**
 * MainActivity — entry point for the Smart Riyal Android app.
 *
 * Capacitor automatically discovers plugins registered via @CapacitorPlugin,
 * so SmsPlugin is available to JavaScript as Capacitor.Plugins.SmsPlugin
 * without needing explicit registration here.
 */
public class MainActivity extends BridgeActivity {

    @Override
    public void onCreate(Bundle savedInstanceState) {
        registerPlugin(SmsPlugin.class);
        super.onCreate(savedInstanceState);
    }
}
