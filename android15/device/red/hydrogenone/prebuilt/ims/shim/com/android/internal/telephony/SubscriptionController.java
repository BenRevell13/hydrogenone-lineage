package com.android.internal.telephony;

import android.telephony.SubscriptionManager;

/** Stand-in for the class Android 14 removed; RED's IMS service only asks it for a subscription id. */
public class SubscriptionController {
    private static final SubscriptionController sInstance = new SubscriptionController();

    public static SubscriptionController getInstance() {
        return sInstance;
    }

    public int getSubIdUsingPhoneId(int phoneId) {
        return SubscriptionManager.getSubscriptionId(phoneId);
    }
}
