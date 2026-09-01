import com.pedro.rtspserver.RtspServerCamera2
import java.lang.reflect.Method

fun main() {
    val methods = RtspServerCamera2::class.java.methods
    for (m in methods) {
        println(m.name)
    }
}
