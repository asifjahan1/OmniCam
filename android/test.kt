import com.pedro.rtspserver.RtspServerCamera2
import com.pedro.common.ConnectChecker

fun main() {
    val clazz = RtspServerCamera2::class.java
    clazz.constructors.forEach {
        println(it)
    }
}
