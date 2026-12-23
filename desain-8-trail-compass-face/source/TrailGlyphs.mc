import Toybox.WatchUi;

/* Generated opaque glyph atlas - supersampled 4x, cropped to ink box. Ukuran persis referensi/preview. */
module TrailGlyphs {

    public const DL_BASE = 13;
    public const DL_SPACE = 4.5;
    public const DL_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-";
    public const DL_W = [10.9, 9.8, 10.1, 11.7, 8.4, 8.2, 11.3, 11.9, 4.7, 6.4, 9.9, 7.9, 15, 12.5, 12.3, 9.5, 12.3, 10.1, 8.8, 9, 11.4, 10.4, 15.7, 10.1, 9.4, 9.5, 9, 6.5, 9, 9, 9.4, 9, 9.1, 8.7, 9, 9.1, 6.5];
    public const DL_X = [0, 1, 0, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0, 1];
    public const DL = [Rez.Drawables.DL_A, Rez.Drawables.DL_B, Rez.Drawables.DL_C, Rez.Drawables.DL_D, Rez.Drawables.DL_E, Rez.Drawables.DL_F, Rez.Drawables.DL_G, Rez.Drawables.DL_H, Rez.Drawables.DL_I, Rez.Drawables.DL_J, Rez.Drawables.DL_K, Rez.Drawables.DL_L, Rez.Drawables.DL_M, Rez.Drawables.DL_N, Rez.Drawables.DL_O, Rez.Drawables.DL_P, Rez.Drawables.DL_Q, Rez.Drawables.DL_R, Rez.Drawables.DL_S, Rez.Drawables.DL_T, Rez.Drawables.DL_U, Rez.Drawables.DL_V, Rez.Drawables.DL_W, Rez.Drawables.DL_X, Rez.Drawables.DL_Y, Rez.Drawables.DL_Z, Rez.Drawables.DL_N0, Rez.Drawables.DL_N1, Rez.Drawables.DL_N2, Rez.Drawables.DL_N3, Rez.Drawables.DL_N4, Rez.Drawables.DL_N5, Rez.Drawables.DL_N6, Rez.Drawables.DL_N7, Rez.Drawables.DL_N8, Rez.Drawables.DL_N9, Rez.Drawables.DL_Min];

    public const HL_BASE = 16;
    public const HL_SPACE = 5.8;
    public const HL_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-@";
    public const HL_W = [14.9, 13.5, 13.2, 15.6, 11.2, 11, 15, 16.2, 6.7, 9.4, 13.7, 10.8, 20.2, 16.7, 16, 13, 16, 13.8, 11.8, 12.4, 15.3, 14.1, 21.2, 13.8, 12.8, 12.8, 12.2, 12.2, 12.2, 12.2, 12.2, 12.2, 12.2, 12.2, 12.2, 12.2, 8.5, 14.9];
    public const HL_X = [0, 1, 0, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1, 0, 1, 1, 0, 1, 0, 0, 0, 0, 0, 0, 2, 1, 1, 0, 1, 1, 1, 0, 0, 1, 1];
    public const HL = [Rez.Drawables.HL_A, Rez.Drawables.HL_B, Rez.Drawables.HL_C, Rez.Drawables.HL_D, Rez.Drawables.HL_E, Rez.Drawables.HL_F, Rez.Drawables.HL_G, Rez.Drawables.HL_H, Rez.Drawables.HL_I, Rez.Drawables.HL_J, Rez.Drawables.HL_K, Rez.Drawables.HL_L, Rez.Drawables.HL_M, Rez.Drawables.HL_N, Rez.Drawables.HL_O, Rez.Drawables.HL_P, Rez.Drawables.HL_Q, Rez.Drawables.HL_R, Rez.Drawables.HL_S, Rez.Drawables.HL_T, Rez.Drawables.HL_U, Rez.Drawables.HL_V, Rez.Drawables.HL_W, Rez.Drawables.HL_X, Rez.Drawables.HL_Y, Rez.Drawables.HL_Z, Rez.Drawables.HL_N0, Rez.Drawables.HL_N1, Rez.Drawables.HL_N2, Rez.Drawables.HL_N3, Rez.Drawables.HL_N4, Rez.Drawables.HL_N5, Rez.Drawables.HL_N6, Rez.Drawables.HL_N7, Rez.Drawables.HL_N8, Rez.Drawables.HL_N9, Rez.Drawables.HL_Min, Rez.Drawables.HL_Heart];

    public const ST_BASE = 15;
    public const ST_SPACE = 5.1;
    public const ST_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.";
    public const ST_W = [12.5, 11.3, 11.6, 13.4, 9.7, 9.4, 13, 13.7, 5.4, 7.4, 11.4, 9.1, 17.3, 14.3, 14.1, 10.9, 14.1, 11.6, 10.2, 10.3, 13.1, 12, 18, 11.6, 10.8, 11, 10.4, 7.5, 10.4, 10.4, 10.8, 10.4, 10.4, 10, 10.4, 10.4, 4.5];
    public const ST_X = [0, 1, 0, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1, 0, 1, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 0, 0, 0, 0];
    public const ST = [Rez.Drawables.ST_A, Rez.Drawables.ST_B, Rez.Drawables.ST_C, Rez.Drawables.ST_D, Rez.Drawables.ST_E, Rez.Drawables.ST_F, Rez.Drawables.ST_G, Rez.Drawables.ST_H, Rez.Drawables.ST_I, Rez.Drawables.ST_J, Rez.Drawables.ST_K, Rez.Drawables.ST_L, Rez.Drawables.ST_M, Rez.Drawables.ST_N, Rez.Drawables.ST_O, Rez.Drawables.ST_P, Rez.Drawables.ST_Q, Rez.Drawables.ST_R, Rez.Drawables.ST_S, Rez.Drawables.ST_T, Rez.Drawables.ST_U, Rez.Drawables.ST_V, Rez.Drawables.ST_W, Rez.Drawables.ST_X, Rez.Drawables.ST_Y, Rez.Drawables.ST_Z, Rez.Drawables.ST_N0, Rez.Drawables.ST_N1, Rez.Drawables.ST_N2, Rez.Drawables.ST_N3, Rez.Drawables.ST_N4, Rez.Drawables.ST_N5, Rez.Drawables.ST_N6, Rez.Drawables.ST_N7, Rez.Drawables.ST_N8, Rez.Drawables.ST_N9, Rez.Drawables.ST_Dot];

    public const BIG_BASE = 43;
    public const BIG_SPACE = 16.1;
    public const BIG_CHARS = "0123456789:";
    public const BIG_W = [33.6, 33.6, 33.6, 33.6, 33.6, 33.6, 33.6, 33.6, 33.6, 33.6, 15.9];
    public const BIG_X = [2, 6, 2, 3, 1, 4, 3, 2, 2, 2, 2];
    public const BIG_SAND = [Rez.Drawables.Big_0, Rez.Drawables.Big_1, Rez.Drawables.Big_2, Rez.Drawables.Big_3, Rez.Drawables.Big_4, Rez.Drawables.Big_5, Rez.Drawables.Big_6, Rez.Drawables.Big_7, Rez.Drawables.Big_8, Rez.Drawables.Big_9, Rez.Drawables.Big_Colon];
}