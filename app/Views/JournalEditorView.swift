import SwiftUI
import SwiftData
import PhotosUI
@preconcurrency import AVFoundation

struct JournalEditorView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @StateObject private var mediaService = MediaService.shared
    
    let entry: JournalEntry?
    
    @State private var title: String = ""
    @State private var content: String = ""
    @State private var mediaAttachments: [String] = []
    @State private var entryId: UUID
    
    @State private var showingPhotoPicker = false
    @State private var showingCamera = false
    @State private var showingVideoRecorder = false
    @State private var selectedPhotoItem: PhotosPickerItem?
    
    init(entry: JournalEntry?) {
        self.entry = entry
        _entryId = State(initialValue: entry?.id ?? UUID())
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Button("Cancel") {
                    dismiss()
                }
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                
                Spacer()
                
                Text(entry == nil ? "New Entry" : "Edit Entry")
                    .font(.system(size: 15, weight: .medium))
                
                Spacer()
                
                Button("Save") {
                    save()
                }
                .font(.system(size: 15, weight: .medium))
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Title
                    TextField("Title (optional)", text: $title)
                        .font(.system(size: 20, weight: .medium))
                        .padding(.horizontal, 20)
                    
                    // Content
                    ZStack(alignment: .topLeading) {
                        if content.isEmpty {
                            Text("Start writing...")
                                .font(.system(size: 16))
                                .foregroundStyle(.tertiary)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 8)
                        }
                        
                        TextEditor(text: $content)
                            .font(.system(size: 16))
                            .scrollContentBackground(.hidden)
                            .padding(.horizontal, 20)
                            .frame(minHeight: 200)
                    }
                    
                    // Media attachments
                    if !mediaAttachments.isEmpty {
                        mediaGrid
                    }
                    
                    // Recording indicator
                    if mediaService.isRecording {
                        recordingIndicator
                    }
                }
                .padding(.bottom, 100)
            }
            
            // Media toolbar
            mediaToolbar
        }
        .background(Color(.systemBackground))
        .photosPicker(isPresented: $showingPhotoPicker, selection: $selectedPhotoItem, matching: .images)
        .onChange(of: selectedPhotoItem) { _, newValue in
            if let item = newValue {
                loadPhoto(from: item)
            }
        }
        .fullScreenCover(isPresented: $showingCamera) {
            CameraView(entryId: entryId) { filename in
                if let filename = filename {
                    mediaAttachments.append(filename)
                }
            }
        }
        .fullScreenCover(isPresented: $showingVideoRecorder) {
            VideoRecorderView(entryId: entryId) { filename in
                if let filename = filename {
                    mediaAttachments.append(filename)
                }
            }
        }
        .onAppear {
            if let entry = entry {
                title = entry.title
                content = entry.content
                mediaAttachments = entry.mediaAttachments
                entryId = entry.id
            }
        }
    }
    
    private var mediaGrid: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(mediaAttachments, id: \.self) { filename in
                    MediaThumbnailView(filename: filename, entryId: entryId) {
                        removeMedia(filename)
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }
    
    private var recordingIndicator: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(.red)
                .frame(width: 8, height: 8)
            
            Text(formatDuration(mediaService.recordingDuration))
                .font(.system(size: 14, design: .monospaced))
            
            Spacer()
            
            Button("Stop") {
                stopRecording()
            }
            .font(.system(size: 14, weight: .medium))
            .foregroundStyle(.red)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .padding(.horizontal, 20)
    }
    
    private var mediaToolbar: some View {
        HStack(spacing: 20) {
            // Voice recording
            Button {
                if mediaService.isRecording {
                    stopRecording()
                } else {
                    startRecording()
                }
            } label: {
                Image(systemName: mediaService.isRecording ? "stop.circle.fill" : "mic")
                    .font(.system(size: 20))
                    .foregroundStyle(mediaService.isRecording ? .red : .primary)
            }
            .buttonStyle(.plain)
            
            // Photo from library
            Button {
                showingPhotoPicker = true
            } label: {
                Image(systemName: "photo")
                    .font(.system(size: 20))
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)
            
            // Camera photo
            Button {
                showingCamera = true
            } label: {
                Image(systemName: "camera")
                    .font(.system(size: 20))
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)
            
            // Video
            Button {
                showingVideoRecorder = true
            } label: {
                Image(systemName: "video")
                    .font(.system(size: 20))
                    .foregroundStyle(.primary)
            }
            .buttonStyle(.plain)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(.systemGray6).opacity(0.5))
    }
    
    private func save() {
        if let entry = entry {
            entry.title = title
            entry.content = content
            entry.mediaAttachments = mediaAttachments
            entry.updatedAt = Date()
        } else {
            let newEntry = JournalEntry(
                title: title,
                content: content,
                mediaAttachments: mediaAttachments
            )
            // Use the same ID we've been using for media
            newEntry.id = entryId
            modelContext.insert(newEntry)
        }
        dismiss()
    }
    
    private func startRecording() {
        Task {
            do {
                _ = try await mediaService.startAudioRecording(for: entryId)
            } catch {
                print("Recording failed: \(error)")
            }
        }
    }
    
    private func stopRecording() {
        if let filename = mediaService.stopAudioRecording() {
            mediaAttachments.append(filename)
        }
    }
    
    private func loadPhoto(from item: PhotosPickerItem) {
        Task {
            guard let data = try? await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else { return }
            
            do {
                let filename = try MediaService.shared.saveImage(image, for: entryId)
                await MainActor.run {
                    mediaAttachments.append(filename)
                }
            } catch {
                print("Failed to save photo: \(error)")
            }
        }
    }
    
    private func removeMedia(_ filename: String) {
        mediaAttachments.removeAll { $0 == filename }
        MediaService.shared.deleteMedia(filename: filename, for: entryId)
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

struct MediaThumbnailView: View {
    let filename: String
    let entryId: UUID
    let onDelete: () -> Void
    
    @State private var showingPlayer = false
    
    private var isAudio: Bool {
        filename.hasSuffix(".m4a")
    }
    
    private var isVideo: Bool {
        filename.hasSuffix(".mov") || filename.hasSuffix(".mp4")
    }
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Button {
                if isAudio || isVideo {
                    showingPlayer = true
                }
            } label: {
                ZStack {
                    if let thumbnail = MediaService.shared.mediaThumbnail(filename: filename, for: entryId) {
                        Image(uiImage: thumbnail)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 80, height: 80)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    } else {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(.systemGray5))
                            .frame(width: 80, height: 80)
                            .overlay {
                                Image(systemName: iconForFile(filename))
                                    .font(.system(size: 24))
                                    .foregroundStyle(.secondary)
                            }
                    }
                    
                    if isAudio || isVideo {
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white.opacity(0.9))
                            .shadow(radius: 2)
                    }
                }
            }
            .buttonStyle(.plain)
            
            Button {
                onDelete()
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(.white, .black.opacity(0.6))
            }
            .offset(x: 6, y: -6)
        }
        .fullScreenCover(isPresented: $showingPlayer) {
            if isAudio {
                AudioPlayerView(url: MediaService.shared.getMediaURL(filename: filename, for: entryId))
            } else if isVideo {
                VideoPlayerView(url: MediaService.shared.getMediaURL(filename: filename, for: entryId))
            }
        }
    }
    
    private func iconForFile(_ filename: String) -> String {
        if filename.hasSuffix(".m4a") {
            return "waveform"
        } else if filename.hasSuffix(".mov") || filename.hasSuffix(".mp4") {
            return "video"
        } else {
            return "photo"
        }
    }
}

// MARK: - Audio Player View

struct AudioPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    let url: URL
    
    @StateObject private var player = AudioPlayerModel()
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                Image(systemName: "waveform")
                    .font(.system(size: 80))
                    .foregroundStyle(.white.opacity(0.6))
                
                Text(formatTime(player.currentTime))
                    .font(.system(size: 48, weight: .light, design: .monospaced))
                    .foregroundStyle(.white)
                
                HStack(spacing: 40) {
                    Button {
                        player.seek(by: -10)
                    } label: {
                        Image(systemName: "gobackward.10")
                            .font(.system(size: 32))
                            .foregroundStyle(.white)
                    }
                    
                    Button {
                        player.togglePlayPause()
                    } label: {
                        Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 72))
                            .foregroundStyle(.white)
                    }
                    
                    Button {
                        player.seek(by: 10)
                    } label: {
                        Image(systemName: "goforward.10")
                            .font(.system(size: 32))
                            .foregroundStyle(.white)
                    }
                }
                
                Spacer()
            }
            
            VStack {
                HStack {
                    Button {
                        player.stop()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .padding()
                    }
                    Spacer()
                }
                Spacer()
            }
        }
        .onAppear {
            player.load(url: url)
        }
        .onDisappear {
            player.stop()
        }
    }
    
    private func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

class AudioPlayerModel: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    
    private var audioPlayer: AVAudioPlayer?
    private var timer: Timer?
    
    func load(url: URL) {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            try session.setActive(true)
            
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.delegate = self
            audioPlayer?.prepareToPlay()
        } catch {
            print("Failed to load audio: \(error)")
        }
    }
    
    func togglePlayPause() {
        guard let player = audioPlayer else { return }
        
        if player.isPlaying {
            player.pause()
            timer?.invalidate()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
            timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
                self?.currentTime = self?.audioPlayer?.currentTime ?? 0
            }
        }
    }
    
    func seek(by seconds: TimeInterval) {
        guard let player = audioPlayer else { return }
        let newTime = max(0, min(player.duration, player.currentTime + seconds))
        player.currentTime = newTime
        currentTime = newTime
    }
    
    func stop() {
        audioPlayer?.stop()
        timer?.invalidate()
        isPlaying = false
    }
    
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        isPlaying = false
        currentTime = 0
        timer?.invalidate()
    }
}

// MARK: - Video Player View

import AVKit

struct VideoPlayerView: View {
    @Environment(\.dismiss) private var dismiss
    let url: URL
    
    @State private var player: AVPlayer?
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            if let player = player {
                VideoPlayer(player: player)
                    .ignoresSafeArea()
            }
            
            VStack {
                HStack {
                    Button {
                        player?.pause()
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .padding()
                            .background(.black.opacity(0.5))
                            .clipShape(Circle())
                    }
                    Spacer()
                }
                .padding()
                Spacer()
            }
        }
        .onAppear {
            player = AVPlayer(url: url)
            player?.play()
        }
        .onDisappear {
            player?.pause()
            player = nil
        }
    }
}

// MARK: - Camera View

struct CameraView: View {
    @Environment(\.dismiss) private var dismiss
    let entryId: UUID
    let onCapture: (String?) -> Void
    
    @StateObject private var camera = CameraModel()
    
    var body: some View {
        ZStack {
            CameraPreviewView(session: camera.session)
                .ignoresSafeArea()
            
            VStack {
                HStack {
                    Button {
                        onCapture(nil)
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .padding()
                    }
                    
                    Spacer()
                    
                    Button {
                        camera.switchCamera()
                    } label: {
                        Image(systemName: "camera.rotate")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .padding()
                    }
                }
                
                Spacer()
                
                Button {
                    camera.capturePhoto { image in
                        if let image = image {
                            do {
                                let filename = try MediaService.shared.saveImage(image, for: entryId)
                                onCapture(filename)
                            } catch {
                                onCapture(nil)
                            }
                        } else {
                            onCapture(nil)
                        }
                        dismiss()
                    }
                } label: {
                    Circle()
                        .stroke(.white, lineWidth: 4)
                        .frame(width: 72, height: 72)
                        .overlay {
                            Circle()
                                .fill(.white)
                                .frame(width: 60, height: 60)
                        }
                }
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            camera.checkPermissions()
        }
    }
}

class CameraModel: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    @Published var session = AVCaptureSession()
    @Published var isUsingFrontCamera = false
    
    private let output = AVCapturePhotoOutput()
    private var captureCompletion: ((UIImage?) -> Void)?
    private var currentInput: AVCaptureDeviceInput?
    
    func checkPermissions() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupCamera(position: .back)
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                if granted {
                    DispatchQueue.main.async {
                        self?.setupCamera(position: .back)
                    }
                }
            }
        default:
            break
        }
    }
    
    private func setupCamera(position: AVCaptureDevice.Position) {
        session.beginConfiguration()
        
        // Remove existing input
        if let currentInput = currentInput {
            session.removeInput(currentInput)
        }
        
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let input = try? AVCaptureDeviceInput(device: device) else {
            session.commitConfiguration()
            return
        }
        
        if session.canAddInput(input) {
            session.addInput(input)
            currentInput = input
        }
        
        if !session.outputs.contains(output) && session.canAddOutput(output) {
            session.addOutput(output)
        }
        
        session.commitConfiguration()
        
        if !session.isRunning {
            DispatchQueue.global(qos: .background).async { [weak self] in
                self?.session.startRunning()
            }
        }
        
        isUsingFrontCamera = position == .front
    }
    
    func switchCamera() {
        let newPosition: AVCaptureDevice.Position = isUsingFrontCamera ? .back : .front
        setupCamera(position: newPosition)
    }
    
    func capturePhoto(completion: @escaping (UIImage?) -> Void) {
        captureCompletion = completion
        let settings = AVCapturePhotoSettings()
        output.capturePhoto(with: settings, delegate: self)
    }
    
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else {
            captureCompletion?(nil)
            return
        }
        captureCompletion?(image)
    }
}

struct CameraPreviewView: UIViewRepresentable {
    let session: AVCaptureSession
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: .zero)
        let previewLayer = AVCaptureVideoPreviewLayer(session: session)
        previewLayer.videoGravity = .resizeAspectFill
        view.layer.addSublayer(previewLayer)
        
        DispatchQueue.main.async {
            previewLayer.frame = view.bounds
        }
        
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        if let layer = uiView.layer.sublayers?.first as? AVCaptureVideoPreviewLayer {
            layer.frame = uiView.bounds
        }
    }
}

// MARK: - Video Recorder View

struct VideoRecorderView: View {
    @Environment(\.dismiss) private var dismiss
    let entryId: UUID
    let onCapture: (String?) -> Void
    
    @StateObject private var recorder = VideoRecorderModel()
    @State private var hasFinished = false
    
    var body: some View {
        ZStack {
            CameraPreviewView(session: recorder.session)
                .ignoresSafeArea()
            
            VStack {
                HStack {
                    Button {
                        if recorder.isRecording {
                            recorder.stopRecording()
                        }
                        onCapture(nil)
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 20))
                            .foregroundStyle(.white)
                            .padding()
                    }
                    
                    Spacer()
                    
                    if recorder.isRecording {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(.red)
                                .frame(width: 8, height: 8)
                            Text(formatDuration(recorder.duration))
                                .font(.system(size: 14, design: .monospaced))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.5))
                        .cornerRadius(4)
                    }
                    
                    Spacer()
                    
                    if !recorder.isRecording {
                        Button {
                            recorder.switchCamera()
                        } label: {
                            Image(systemName: "camera.rotate")
                                .font(.system(size: 20))
                                .foregroundStyle(.white)
                                .padding()
                        }
                    } else {
                        Color.clear.frame(width: 52, height: 52)
                    }
                }
                
                Spacer()
                
                Button {
                    if recorder.isRecording {
                        recorder.stopRecording()
                    } else {
                        recorder.startRecording(for: entryId)
                    }
                } label: {
                    Circle()
                        .stroke(.white, lineWidth: 4)
                        .frame(width: 72, height: 72)
                        .overlay {
                            if recorder.isRecording {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(.red)
                                    .frame(width: 28, height: 28)
                            } else {
                                Circle()
                                    .fill(.red)
                                    .frame(width: 60, height: 60)
                            }
                        }
                }
                .padding(.bottom, 40)
            }
        }
        .onAppear {
            recorder.checkPermissions()
        }
        .onReceive(recorder.$savedFilename) { filename in
            if let filename = filename, !hasFinished {
                hasFinished = true
                onCapture(filename)
                dismiss()
            }
        }
    }
    
    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        return String(format: "%d:%02d", minutes, seconds)
    }
}

@MainActor
class VideoRecorderModel: NSObject, ObservableObject, AVCaptureFileOutputRecordingDelegate {
    @Published var session = AVCaptureSession()
    @Published var isRecording = false
    @Published var duration: TimeInterval = 0
    @Published var isUsingFrontCamera = false
    @Published var savedFilename: String?
    
    private let output = AVCaptureMovieFileOutput()
    private var timer: Timer?
    private var entryId: UUID?
    private var currentVideoInput: AVCaptureDeviceInput?
    private var currentAudioInput: AVCaptureDeviceInput?
    
    func checkPermissions() {
        Task {
            let videoGranted = await MediaService.shared.requestCameraPermission()
            let audioGranted = await MediaService.shared.requestMicrophonePermission()
            
            if videoGranted && audioGranted {
                setupCamera(position: .back)
            }
        }
    }
    
    private func setupCamera(position: AVCaptureDevice.Position) {
        session.beginConfiguration()
        
        // Remove existing video input
        if let currentVideoInput = currentVideoInput {
            session.removeInput(currentVideoInput)
        }
        
        // Video
        guard let videoDevice = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let videoInput = try? AVCaptureDeviceInput(device: videoDevice) else {
            session.commitConfiguration()
            return
        }
        
        if session.canAddInput(videoInput) {
            session.addInput(videoInput)
            currentVideoInput = videoInput
        }
        
        // Audio (only add once)
        if currentAudioInput == nil {
            if let audioDevice = AVCaptureDevice.default(for: .audio),
               let audioInput = try? AVCaptureDeviceInput(device: audioDevice) {
                if session.canAddInput(audioInput) {
                    session.addInput(audioInput)
                    currentAudioInput = audioInput
                }
            }
        }
        
        if !session.outputs.contains(output) && session.canAddOutput(output) {
            session.addOutput(output)
        }
        
        session.commitConfiguration()
        
        if !session.isRunning {
            nonisolated(unsafe) let session = self.session
            DispatchQueue.global(qos: .background).async {
                session.startRunning()
            }
        }
        
        isUsingFrontCamera = position == .front
    }
    
    func switchCamera() {
        let newPosition: AVCaptureDevice.Position = isUsingFrontCamera ? .back : .front
        setupCamera(position: newPosition)
    }
    
    func startRecording(for entryId: UUID) {
        self.entryId = entryId
        savedFilename = nil
        
        let directory = MediaService.shared.getMediaDirectory(for: entryId)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        
        let filename = "video_\(Date().timeIntervalSince1970).mov"
        let outputURL = directory.appendingPathComponent(filename)
        
        output.startRecording(to: outputURL, recordingDelegate: self)
        isRecording = true
        duration = 0
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.duration += 0.1
            }
        }
    }
    
    func stopRecording() {
        guard output.isRecording else { return }
        output.stopRecording()
        timer?.invalidate()
        timer = nil
        isRecording = false
    }
    
    nonisolated func fileOutput(_ output: AVCaptureFileOutput, didFinishRecordingTo outputFileURL: URL, from connections: [AVCaptureConnection], error: Error?) {
        Task { @MainActor in
            if error == nil {
                self.savedFilename = outputFileURL.lastPathComponent
            }
        }
    }
}

#Preview {
    JournalEditorView(entry: nil)
        .modelContainer(for: [JournalEntry.self], inMemory: true)
}
