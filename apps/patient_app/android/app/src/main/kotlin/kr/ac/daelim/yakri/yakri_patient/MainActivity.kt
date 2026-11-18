package kr.ac.daelim.yakri.yakri_patient

import android.net.Uri
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/// 기기 내 처방전 글자 인식. Android는 ML Kit을 그대로 쓴다.
///
/// iOS는 Apple Vision(`PrescriptionTextRecognizer.swift`)으로 구현했다. ML Kit의
/// arm64 시뮬레이터 미지원은 iOS 바이너리 배포만의 문제이고, Android는 Gradle로
/// 받으므로 해당 제약이 없다.
///
/// 이미지는 기기를 벗어나지 않는다. 호출자가 임시 파일을 즉시 삭제한다.
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method != "recognizeLines" && call.method != "recognizeInventoryBlocks") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val path = call.argument<String>("path")
                if (path == null) {
                    result.error("missing_path", "인식할 이미지 경로가 필요합니다.", null)
                    return@setMethodCallHandler
                }
                recognizeLines(path, call.method == "recognizeInventoryBlocks", result)
            }
    }

    private fun recognizeLines(path: String, inventory: Boolean, result: MethodChannel.Result) {
        val file = File(path)
        if (!file.exists()) {
            result.error("unreadable_image", "이미지를 열지 못했습니다.", null)
            return
        }

        val image = try {
            InputImage.fromFilePath(this, Uri.fromFile(file))
        } catch (error: Exception) {
            result.error("unreadable_image", "이미지를 열지 못했습니다.", null)
            return
        }

        val recognizer = TextRecognition.getClient(KoreanTextRecognizerOptions.Builder().build())
        recognizer.process(image)
            .addOnSuccessListener { recognized ->
                if (inventory) {
                    val width = if (image.rotationDegrees % 180 == 0) image.width else image.height
                    val height = if (image.rotationDegrees % 180 == 0) image.height else image.width
                    val rawLines = recognized.textBlocks.flatMap { block -> block.lines }
                    if (rawLines.size > 2000 || rawLines.sumOf { it.text.length } > 100000) {
                        recognizer.close()
                        result.error("inventory_ocr_too_large", "표를 나눠 촬영해 주세요.", null)
                        return@addOnSuccessListener
                    }
                    val blocks = rawLines.mapNotNull { line ->
                        val box = line.boundingBox ?: return@mapNotNull null
                        if (width <= 0 || height <= 0) return@mapNotNull null
                        mapOf(
                            "text" to line.text,
                            "left" to box.left.toDouble() / width,
                            "top" to box.top.toDouble() / height,
                            "width" to box.width().toDouble() / width,
                            "height" to box.height().toDouble() / height
                        )
                    }
                    recognizer.close()
                    result.success(blocks)
                } else {
                    val lines = recognized.textBlocks.flatMap { block ->
                        block.lines.map { line -> line.text }
                    }
                    recognizer.close()
                    result.success(lines)
                }
            }
            .addOnFailureListener { error ->
                recognizer.close()
                result.error("recognition_failed", error.localizedMessage, null)
            }
    }

    private companion object {
        const val CHANNEL = "kr.ac.daelim.yakri/prescription_ocr"
    }
}
