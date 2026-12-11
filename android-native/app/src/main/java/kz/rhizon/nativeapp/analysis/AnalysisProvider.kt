package kz.rhizon.nativeapp.analysis

import kz.rhizon.nativeapp.data.Measurement

data class Calibration(val millimetersPerPixel: Double) { init { require(millimetersPerPixel.isFinite() && millimetersPerPixel > 0) } }
data class RootAnalysis(val providerVersion: String, val experimental: Boolean, val lengthMm: Double?, val maskPath: String?)
interface RootAnalysisProvider {
    suspend fun analyze(measurement: Measurement, calibration: Calibration?): RootAnalysis
}
data class MultiViewInput(val imagePaths: List<String>, val calibration: Calibration) { init { require(imagePaths.size >= 3) } }
interface ReconstructionProvider { suspend fun reconstruct(input: MultiViewInput): String }
interface AssistantProvider { suspend fun reply(question: String, explicitlySharedMeasurements: List<Measurement>): String }
// No implementation is registered: provider configuration and validation must precede any analysis claims.
