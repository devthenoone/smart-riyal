/**
 * install-plugins.js
 * Run this AFTER `npx cap add android` to copy the custom SMS plugin
 * into the generated Android project.
 *
 *   node mobile/install-plugins.js
 */

const fs   = require('fs');
const path = require('path');

const SRC  = path.join(__dirname, 'android');
const DEST = path.join(__dirname, '..', 'android', 'app', 'src', 'main', 'java', 'com', 'smartriyal', 'budget');
const XML_DEST = path.join(__dirname, '..', 'android', 'app', 'src', 'main', 'res', 'xml');

const JAVA_FILES = [
    'SmsPlugin.java',
    'SmsBroadcastReceiver.java',
    'MainActivity.java',
];

console.log('\n📦 Smart Riyal — Installing native plugins...\n');

// Ensure destination exists
[DEST, XML_DEST].forEach(d => {
    if (!fs.existsSync(d)) {
        fs.mkdirSync(d, { recursive: true });
        console.log(`  ✓ Created ${d}`);
    }
});

// Copy Java files
JAVA_FILES.forEach(file => {
    const src  = path.join(SRC, file);
    const dest = path.join(DEST, file);
    if (fs.existsSync(src)) {
        fs.copyFileSync(src, dest);
        console.log(`  ✓ Copied ${file} → android/app/.../java/com/smartriyal/budget/`);
    } else {
        console.warn(`  ⚠  Missing: ${src}`);
    }
});

// Copy file_paths.xml
const fpSrc  = path.join(SRC, 'file_paths.xml');
const fpDest = path.join(XML_DEST, 'file_paths.xml');
if (fs.existsSync(fpSrc)) {
    fs.copyFileSync(fpSrc, fpDest);
    console.log('  ✓ Copied file_paths.xml → android/app/.../res/xml/');
}

// Patch AndroidManifest.xml with SMS permissions
const manifestPath = path.join(__dirname, '..', 'android', 'app', 'src', 'main', 'AndroidManifest.xml');
if (fs.existsSync(manifestPath)) {
    let manifest = fs.readFileSync(manifestPath, 'utf8');
    const alreadyPatched = manifest.includes('RECEIVE_SMS');

    if (!alreadyPatched) {
        // Add permissions before <application
        const SMS_PERMS = `
    <!-- Smart Riyal: SMS auto-tracking -->
    <uses-permission android:name="android.permission.RECEIVE_SMS" />
    <uses-permission android:name="android.permission.READ_SMS" />
    <uses-permission android:name="android.permission.USE_BIOMETRIC" />
    <uses-permission android:name="android.permission.USE_FINGERPRINT" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />

`;
        manifest = manifest.replace('<application', SMS_PERMS + '    <application');

        // Add receiver + provider inside <application
        const SMS_RECEIVER = `
        <!-- Smart Riyal: background SMS receiver -->
        <receiver
            android:name=".SmsBroadcastReceiver"
            android:exported="true"
            android:enabled="true">
            <intent-filter android:priority="999">
                <action android:name="android.provider.Telephony.SMS_RECEIVED"/>
            </intent-filter>
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
            </intent-filter>
        </receiver>

        <!-- File provider for camera uploads -->
        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="\${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths"/>
        </provider>
`;
        manifest = manifest.replace('</application>', SMS_RECEIVER + '    </application>');
        fs.writeFileSync(manifestPath, manifest, 'utf8');
        console.log('  ✓ Patched AndroidManifest.xml with SMS + camera permissions');
    } else {
        console.log('  ℹ  AndroidManifest.xml already patched');
    }
}

console.log('\n✅ Done! Run: npx cap open android\n');
