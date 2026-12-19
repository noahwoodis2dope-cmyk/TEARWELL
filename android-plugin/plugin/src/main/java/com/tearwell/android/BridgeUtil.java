package com.tearwell.android;

/** Small helpers for the TearwellBridge plugin. */
final class BridgeUtil {
    private BridgeUtil() {
    }

    /**
     * JavaScript run when the player presses Back on the phone.
     * It asks the game which screen is open:
     *   play / pause -> send Escape (the game pause toggle), stay in the app
     *   forge        -> send Escape (close the forge), stay in the app
     *   anything else-> answer "exit" so Godot can close the app
     */
    static String backButtonScript() {
        return "(function(){try{"
                + "var s=(typeof state!=='undefined')?state:'';"
                + "if(s==='play'||s==='pause'){onkeydown(new KeyboardEvent('keydown',{key:'Escape'}));return 'handled';}"
                + "if(s==='forge'){onkeydown(new KeyboardEvent('keydown',{key:'Escape'}));return 'handled';}"
                + "return 'exit';"
                + "}catch(e){return 'exit';}})()";
    }
}
