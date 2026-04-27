package com.example.women;

import android.Manifest;
import android.content.pm.PackageManager;
import android.telephony.SmsManager;
import android.view.KeyEvent;
import androidx.annotation.NonNull;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.EventChannel;
import io.flutter.plugin.common.MethodChannel;
import java.util.ArrayList;

public class MainActivity extends FlutterActivity {
    private static final String VOLUME_CHANNEL = "com.example.women/volume_keys";
    private static final String SMS_CHANNEL = "com.example.women/sms";
    private static final int SMS_PERMISSION_CODE = 101;
    private EventChannel.EventSink volumeSink;

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);

        // Volume key event channel
        new EventChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), VOLUME_CHANNEL)
            .setStreamHandler(new EventChannel.StreamHandler() {
                @Override
                public void onListen(Object arguments, EventChannel.EventSink events) {
                    volumeSink = events;
                }

                @Override
                public void onCancel(Object arguments) {
                    volumeSink = null;
                }
            });

        // SMS method channel — sends SMS in background
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), SMS_CHANNEL)
            .setMethodCallHandler((call, result) -> {
                if (call.method.equals("sendSms")) {
                    String phone = call.argument("phone");
                    String message = call.argument("message");

                    if (phone == null || message == null) {
                        result.error("INVALID_ARGS", "Phone and message are required", null);
                        return;
                    }

                    // Check permission
                    if (ContextCompat.checkSelfPermission(this, Manifest.permission.SEND_SMS)
                            != PackageManager.PERMISSION_GRANTED) {
                        ActivityCompat.requestPermissions(this,
                            new String[]{Manifest.permission.SEND_SMS}, SMS_PERMISSION_CODE);
                        result.error("NO_PERMISSION", "SMS permission not granted", null);
                        return;
                    }

                    try {
                        SmsManager smsManager = SmsManager.getDefault();
                        // Split long messages
                        ArrayList<String> parts = smsManager.divideMessage(message);
                        smsManager.sendMultipartTextMessage(phone, null, parts, null, null);
                        result.success(true);
                    } catch (Exception e) {
                        result.error("SMS_FAILED", e.getMessage(), null);
                    }
                } else {
                    result.notImplemented();
                }
            });
    }

    @Override
    public boolean onKeyDown(int keyCode, KeyEvent event) {
        if (keyCode == KeyEvent.KEYCODE_VOLUME_UP || keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
            if (volumeSink != null) {
                volumeSink.success(keyCode == KeyEvent.KEYCODE_VOLUME_UP ? "up" : "down");
            }
            return true;
        }
        return super.onKeyDown(keyCode, event);
    }
}
