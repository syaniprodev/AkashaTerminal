package hyv.akasha.terminal

import android.util.Base64
import android.webkit.JavascriptInterface
import com.topjohnwu.superuser.Shell

/* Sync bridge exposed to WebView JS as window.AkashaBridge.
 * All root operations go through akashactl; the app never writes sysfs directly. */
object RootBridge {

    private val bin: String

    init {
        val p = "/data/adb/akasha/scripts/akashactl"
        val ex = exists(p)
        bin = if (ex == "1") p else "/system/bin/sh"
    }

    @JavascriptInterface
    fun exec(cmd: String): String {
        val r = Shell.cmd(bin + " -c " + shQuote(cmd)).exec()
        return (r.out + r.err).joinToString("\n")
    }

    @JavascriptInterface
    fun read(path: String): String = runCmd("cat " + shQuote(path)).out.joinToString("\n")

    @JavascriptInterface
    fun write(path: String, content: String): String {
        val b64 = Base64.encodeToString(content.toByteArray(), Base64.NO_WRAP)
        return runCmd("printf '%s' " + shQuote(b64) + " | base64 -d > " + shQuote(path)).out.joinToString("\n")
    }

    @JavascriptInterface
    fun exists(path: String): String =
        if (runCmd("[ -e " + shQuote(path) + " ] && echo 1 || echo 0").out.firstOrNull() == "1") "1" else "0"

    @JavascriptInterface
    fun rootStatus(): String =
        if (Shell.isAppGrantedRoot() == true) "ok" else "none"

    private fun runCmd(cmd: String): Shell.Result = Shell.cmd(cmd).exec()

    private fun shQuote(s: String): String = "'" + s.replace("'", "'\\''") + "'"
}
