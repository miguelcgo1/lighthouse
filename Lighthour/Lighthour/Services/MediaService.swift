import Foundation
import AVFoundation
import Photos
import UIKit

@MainActor
final class MediaService: NSObject, ObservableObject {
    static let shared = MediaService()
    
    @Published var isRecording = false
    @Published var recordingDuration: TimeInterval = 0
    
    private var audioRecorder: AVAudioRecorder?
    private var recordingTimer: Timer?
    private var currentRecordingURL: URL?
    
    override private init() {
        super.init()
    }
    
    // MARK: - Permissions
    
    func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }
    
    func requestCameraPermission() async -> Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        if status == .authorized {
            return true
        }
        return await AVCaptureDevice.requestAccess(for: .video)
    }
    
    func requestPhotoLibraryPermission() async -> Bool {
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        if status == .authorized || status == .limited {
            return true
        }
        let newStatus = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        return newStatus == .authorized || newStatus == .limited
    }
    
    // MARK: - Audio Recording
    
    func startAudioRecording(for entryId: UUID) async throws -> URL {
        let granted = await requestMicrophonePermission()
        guard granted else {
            throw MediaError.permissionDenied
        }
        
        let directory = getMediaDirectory(for: entryId)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        
        let filename = "audio_\(Date().timeIntervalSince1970).m4a"
        let url = directory.appendingPathComponent(filename)
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]
        
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .default)
        try session.setActive(true)
        
        audioRecorder = try AVAudioRecorder(url: url, settings: settings)
        audioRecorder?.record()
        currentRecordingURL = url
        
        isRecording = true
        recordingDuration = 0
        
        recordingTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.recordingDuration += 0.1
            }
        }
        
        return url
    }
    
    func stopAudioRecording() -> String? {
        audioRecorder?.stop()
        audioRecorder = nil
        recordingTimer?.invalidate()
        recordingTimer = nil
        
        isRecording = false
        recordingDuration = 0
        
        guard let url = currentRecordingURL else { return nil }
        currentRecordingURL = nil
        return url.lastPathComponent
    }
    
    // MARK: - File Management
    
    func getMediaDirectory(for entryId: UUID) -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsPath.appendingPathComponent("Journal/\(entryId.uuidString)", isDirectory: true)
    }
    
    func saveImage(_ image: UIImage, for entryId: UUID) throws -> String {
        let directory = getMediaDirectory(for: entryId)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        
        let filename = "photo_\(Date().timeIntervalSince1970).jpg"
        let url = directory.appendingPathComponent(filename)
        
        guard let data = image.jpegData(compressionQuality: 0.8) else {
            throw MediaError.compressionFailed
        }
        
        try data.write(to: url)
        return filename
    }
    
    func saveVideo(from sourceURL: URL, for entryId: UUID) throws -> String {
        let directory = getMediaDirectory(for: entryId)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        
        let filename = "video_\(Date().timeIntervalSince1970).mov"
        let destinationURL = directory.appendingPathComponent(filename)
        
        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
        return filename
    }
    
    func deleteMedia(filename: String, for entryId: UUID) {
        let directory = getMediaDirectory(for: entryId)
        let fileURL = directory.appendingPathComponent(filename)
        try? FileManager.default.removeItem(at: fileURL)
    }
    
    func getMediaURL(filename: String, for entryId: UUID) -> URL {
        return getMediaDirectory(for: entryId).appendingPathComponent(filename)
    }
    
    func mediaThumbnail(filename: String, for entryId: UUID) -> UIImage? {
        let url = getMediaURL(filename: filename, for: entryId)
        
        if filename.hasSuffix(".jpg") || filename.hasSuffix(".png") {
            return UIImage(contentsOfFile: url.path)
        } else if filename.hasSuffix(".mov") || filename.hasSuffix(".mp4") {
            return generateVideoThumbnail(url: url)
        } else if filename.hasSuffix(".m4a") {
            return UIImage(systemName: "waveform")
        }
        
        return nil
    }
    
    private func generateVideoThumbnail(url: URL) -> UIImage? {
        let asset = AVAsset(url: url)
        let imageGenerator = AVAssetImageGenerator(asset: asset)
        imageGenerator.appliesPreferredTrackTransform = true
        
        do {
            let cgImage = try imageGenerator.copyCGImage(at: .zero, actualTime: nil)
            return UIImage(cgImage: cgImage)
        } catch {
            return UIImage(systemName: "video")
        }
    }
    
    enum MediaError: Error {
        case permissionDenied
        case compressionFailed
        case saveFailed
    }
}
