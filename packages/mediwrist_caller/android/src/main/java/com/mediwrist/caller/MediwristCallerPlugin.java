package com.mediwrist.caller;

import android.Manifest;
import android.content.Context;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.telecom.TelecomManager;
import android.util.Log;

import androidx.annotation.NonNull;

import io.flutter.embedding.engine.plugins.FlutterPlugin;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;

/**
 * Places a call through TelecomManager rather than by starting an
 * ACTION_CALL Activity. Telecom owns the in-call screen, so this works
 * from a background service with no Activity of ours on screen, which
 * Android 10+ would otherwise block. Needs CALL_PHONE, which the app
 * asks for while it is open.
 */
public class MediwristCallerPlugin implements FlutterPlugin, MethodChannel.MethodCallHandler {
    private MethodChannel channel;
    private Context context;

    @Override
    public void onAttachedToEngine(@NonNull FlutterPluginBinding binding) {
        context = binding.getApplicationContext();
        channel = new MethodChannel(binding.getBinaryMessenger(), "mediwrist/caller");
        channel.setMethodCallHandler(this);
    }

    @Override
    public void onDetachedFromEngine(@NonNull FlutterPluginBinding binding) {
        channel.setMethodCallHandler(null);
        channel = null;
    }

    private boolean canCall() {
        return Build.VERSION.SDK_INT >= Build.VERSION_CODES.M
                && context.checkSelfPermission(Manifest.permission.CALL_PHONE) == PackageManager.PERMISSION_GRANTED;
    }

    @Override
    public void onMethodCall(@NonNull MethodCall call, @NonNull MethodChannel.Result result) {
        switch (call.method) {
            case "canCall":
                result.success(canCall());
                break;
            case "placeCall": {
                String number = call.argument("number");
                if (number == null || number.trim().isEmpty() || !canCall()) {
                    result.success(false);
                    return;
                }
                try {
                    TelecomManager telecom = (TelecomManager) context.getSystemService(Context.TELECOM_SERVICE);
                    telecom.placeCall(Uri.fromParts("tel", number.trim(), null), new Bundle());
                    result.success(true);
                } catch (SecurityException e) {
                    Log.w("MediwristCaller", "Call refused: " + e.getMessage());
                    result.success(false);
                }
                break;
            }
            default:
                result.notImplemented();
        }
    }
}
