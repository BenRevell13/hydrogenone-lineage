package com.red.hydrogenone.qcrilam;

import android.app.Application;
import android.media.AudioManager;
import android.os.Handler;
import android.os.HandlerThread;
import android.os.RemoteException;
import android.util.Log;

import java.util.NoSuchElementException;

import vendor.qti.hardware.radio.am.V1_0.IQcRilAudio;
import vendor.qti.hardware.radio.am.V1_0.IQcRilAudioCallback;

/** Registers an audio callback with the RIL of each SIM slot and keeps it registered. */
public class QcRilAmApplication extends Application {
    private static final String TAG = "QcRilAm";
    private static final int SLOT_COUNT = 2;
    private static final long RETRY_MS = 2000;

    private Handler mHandler;
    private AudioManager mAudioManager;
    // Strong references: the HIDL proxies must outlive registration for linkToDeath.
    private final IQcRilAudio[] mRil = new IQcRilAudio[SLOT_COUNT];

    @Override
    public void onCreate() {
        super.onCreate();
        mAudioManager = getSystemService(AudioManager.class);
        HandlerThread thread = new HandlerThread(TAG);
        thread.start();
        mHandler = new Handler(thread.getLooper());
        for (int i = 0; i < SLOT_COUNT; i++) {
            final int index = i;
            mHandler.post(() -> register(index));
        }
    }

    private void register(int index) {
        final String slot = "slot" + (index + 1);
        try {
            IQcRilAudio ril = IQcRilAudio.getService(slot, false /* retry */);
            if (ril == null) {
                throw new NoSuchElementException(slot);
            }
            ril.linkToDeath(cookie -> {
                Log.w(TAG, slot + ": RIL died, registering again");
                mHandler.postDelayed(() -> register(index), RETRY_MS);
            }, index);
            ril.setCallback(new Callback());
            mRil[index] = ril;
            Log.i(TAG, slot + ": audio callback registered");
        } catch (RemoteException | NoSuchElementException e) {
            Log.w(TAG, slot + ": RIL audio service not available yet");
            mHandler.postDelayed(() -> register(index), RETRY_MS);
        }
    }

    private class Callback extends IQcRilAudioCallback.Stub {
        @Override
        public String getParameters(String keys) {
            String result = mAudioManager.getParameters(keys);
            return result == null ? "" : result;
        }

        @Override
        public int setParameters(String params) {
            Log.d(TAG, "setParameters: " + params);
            mAudioManager.setParameters(params);
            return 0;
        }
    }
}
