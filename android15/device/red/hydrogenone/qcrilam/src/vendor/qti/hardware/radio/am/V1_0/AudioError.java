package vendor.qti.hardware.radio.am.V1_0;


public final class AudioError {
    public static final int AUDIO_STATUS_OK = 0;
    public static final int AUDIO_STATUS_GENERIC_FAILURE = 1;
    public static final int AUDIO_STATUS_SERVER_DIED = 2;
    public static final String toString(int o) {
        if (o == AUDIO_STATUS_OK) {
            return "AUDIO_STATUS_OK";
        }
        if (o == AUDIO_STATUS_GENERIC_FAILURE) {
            return "AUDIO_STATUS_GENERIC_FAILURE";
        }
        if (o == AUDIO_STATUS_SERVER_DIED) {
            return "AUDIO_STATUS_SERVER_DIED";
        }
        return "0x" + Integer.toHexString(o);
    }

    public static final String dumpBitfield(int o) {
        java.util.ArrayList<String> list = new java.util.ArrayList<>();
        int flipped = 0;
        list.add("AUDIO_STATUS_OK"); // AUDIO_STATUS_OK == 0
        if ((o & AUDIO_STATUS_GENERIC_FAILURE) == AUDIO_STATUS_GENERIC_FAILURE) {
            list.add("AUDIO_STATUS_GENERIC_FAILURE");
            flipped |= AUDIO_STATUS_GENERIC_FAILURE;
        }
        if ((o & AUDIO_STATUS_SERVER_DIED) == AUDIO_STATUS_SERVER_DIED) {
            list.add("AUDIO_STATUS_SERVER_DIED");
            flipped |= AUDIO_STATUS_SERVER_DIED;
        }
        if (o != flipped) {
            list.add("0x" + Integer.toHexString(o & (~flipped)));
        }
        return String.join(" | ", list);
    }

};

