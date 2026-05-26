//
//  SelfieCameraView.swift
//  lms
//
//  Created by AI Agent on 2026-05-26.
//

import SwiftUI
import AVFoundation
import Observation

@Observable
final class CameraManager: NSObject, AVCapturePhotoCaptureDelegate {
    var session = AVCaptureSession()
    var photoData: Data? = nil
    var isPermissionDenied = false
    var isSessionRunning = false
    var isSimulator = false
    
    private let photoOutput = AVCapturePhotoOutput()
    private var isConfigured = false
    
    override init() {
        super.init()
        #if targetEnvironment(simulator)
        self.isSimulator = true
        #endif
    }
    
    func checkPermissionAndConfigure() {
        if isSimulator {
            self.isSessionRunning = true
            return
        }
        
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            setupSession()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                if granted {
                    DispatchQueue.main.async {
                        self?.setupSession()
                    }
                } else {
                    DispatchQueue.main.async {
                        self?.isPermissionDenied = true
                    }
                }
            }
        case .denied, .restricted:
            self.isPermissionDenied = true
        @unknown default:
            break
        }
    }
    
    private func setupSession() {
        guard !isConfigured else {
            startSession()
            return
        }
        
        session.beginConfiguration()
        session.sessionPreset = .photo
        
        // Setup input (front camera for selfie)
        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
            // Fallback to default if front is missing (e.g. some devices)
            if let fallbackCamera = AVCaptureDevice.default(for: .video) {
                do {
                    let input = try AVCaptureDeviceInput(device: fallbackCamera)
                    if session.canAddInput(input) { session.addInput(input) }
                    if session.canAddOutput(photoOutput) { session.addOutput(photoOutput) }
                    isConfigured = true
                } catch {}
            }
            session.commitConfiguration()
            return
        }
        
        do {
            let input = try AVCaptureDeviceInput(device: camera)
            if session.canAddInput(input) {
                session.addInput(input)
            }
            
            if session.canAddOutput(photoOutput) {
                session.addOutput(photoOutput)
            }
            
            isConfigured = true
        } catch {
            print("Error setting up camera: \(error)")
        }
        
        session.commitConfiguration()
        startSession()
    }
    
    func startSession() {
        if isSimulator {
            self.isSessionRunning = true
            return
        }
        guard isConfigured else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            if !self.session.isRunning {
                self.session.startRunning()
                DispatchQueue.main.async {
                    self.isSessionRunning = true
                }
            }
        }
    }
    
    func stopSession() {
        if isSimulator {
            self.isSessionRunning = false
            return
        }
        guard isConfigured else { return }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            if self.session.isRunning {
                self.session.stopRunning()
                DispatchQueue.main.async {
                    self.isSessionRunning = false
                }
            }
        }
    }
    
    func capturePhoto() {
        if isSimulator {
            // Generate mock image dynamically
            let mockView = SimulatedSelfieView()
            let image = mockView.asUIImage()
            self.photoData = image.jpegData(compressionQuality: 0.8)
            return
        }
        guard session.isRunning else { return }
        let settings = AVCapturePhotoSettings()
        photoOutput.capturePhoto(with: settings, delegate: self)
    }
    
    nonisolated func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error {
            print("Error capturing: \(error)")
            return
        }
        guard let data = photo.fileDataRepresentation() else { return }
        Task { @MainActor in
            self.photoData = data
            self.stopSession()
        }
    }
}

struct CameraPreview: UIViewRepresentable {
    let session: AVCaptureSession
    
    func makeUIView(context: Context) -> VideoPreviewView {
        let view = VideoPreviewView()
        view.videoPreviewLayer.session = session
        view.videoPreviewLayer.videoGravity = .resizeAspectFill
        return view
    }
    
    func updateUIView(_ uiView: VideoPreviewView, context: Context) {}
}

class VideoPreviewView: UIView {
    override class var layerClass: AnyClass {
        return AVCaptureVideoPreviewLayer.self
    }
    
    var videoPreviewLayer: AVCaptureVideoPreviewLayer {
        return layer as! AVCaptureVideoPreviewLayer
    }
}

struct FaceGuideMask: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        // Cover entire screen
        path.addRect(rect)
        
        // Face cutout shape size
        let width = rect.width * 0.65
        let height = rect.height * 0.45
        let ovalRect = CGRect(
            x: (rect.width - width) / 2,
            y: (rect.height - height) / 2 - 40,
            width: width,
            height: height
        )
        path.addEllipse(in: ovalRect)
        
        return path
    }
}

struct SimulatedCameraFeedView: View {
    @State private var phase = 0.0
    
    var body: some View {
        ZStack {
            AngularGradient(
                colors: [Color(hex: "7E58F4").opacity(0.15), Color(hex: "6366f1").opacity(0.25), Color(hex: "7E58F4").opacity(0.15)],
                center: .center,
                angle: .degrees(phase)
            )
            .ignoresSafeArea()
            .onAppear {
                withAnimation(.linear(duration: 6).repeatForever(autoreverses: false)) {
                    phase = 360.0
                }
            }
            
            VStack(spacing: 12) {
                Image(systemName: "person.fill.viewfinder")
                    .font(.system(size: 80))
                    .foregroundColor(.white.opacity(0.35))
                
                Text("CAMERA VIEWFINDER ACTIVE")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.white.opacity(0.4))
                    .tracking(2)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct SimulatedSelfieView: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "7E58F4"), Color(hex: "6366f1")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            VStack(spacing: 20) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 140, height: 140)
                    
                    Image(systemName: "person.crop.circle.fill")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 120, height: 120)
                        .foregroundColor(.white)
                }
                
                VStack(spacing: 4) {
                    Text("Verified KYC Selfie")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                    
                    Text("Simulator Capture")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.8))
                }
            }
        }
        .frame(width: 300, height: 350)
    }
}

extension View {
    @MainActor
    func asUIImage() -> UIImage {
        let controller = UIHostingController(rootView: self)
        let view = controller.view
        
        let targetSize = CGSize(width: 300, height: 350)
        view?.bounds = CGRect(origin: .zero, size: targetSize)
        view?.backgroundColor = .clear
        
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        return renderer.image { _ in
            view?.drawHierarchy(in: view!.bounds, afterScreenUpdates: true)
        }
    }
}

struct SelfieCameraView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var cameraManager = CameraManager()
    let onCapture: (UIImage) -> Void
    
    @State private var capturedImage: UIImage? = nil
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            
            if let image = capturedImage {
                // Photo confirmation screen
                VStack(spacing: 0) {
                    Image(uiImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.black)
                    
                    HStack(spacing: 40) {
                        Button {
                            capturedImage = nil
                            cameraManager.photoData = nil
                            cameraManager.startSession()
                        } label: {
                            Text("Retake")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(width: 130, height: 50)
                                .background(Color.white.opacity(0.15))
                                .cornerRadius(25)
                        }
                        
                        Button {
                            onCapture(image)
                            dismiss()
                        } label: {
                            Text("Use Photo")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(width: 130, height: 50)
                                .background(AppTheme.Colors.primary)
                                .cornerRadius(25)
                        }
                    }
                    .padding(.bottom, 30)
                    .padding(.top, 20)
                }
            } else {
                // Viewfinder layer
                ZStack {
                    if cameraManager.isSimulator {
                        SimulatedCameraFeedView()
                            .ignoresSafeArea()
                    } else if cameraManager.isPermissionDenied {
                        VStack(spacing: 20) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.white.opacity(0.5))
                            
                            Text("Camera Access Required")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(.white)
                            
                            Text("Please enable camera access in Settings to capture your selfie for KYC verification.")
                                .font(.body)
                                .foregroundColor(.white.opacity(0.7))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                            
                            Button {
                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                    UIApplication.shared.open(url)
                                }
                            } label: {
                                Text("Open Settings")
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 12)
                                    .background(AppTheme.Colors.primary)
                                    .cornerRadius(24)
                            }
                        }
                    } else {
                        CameraPreview(session: cameraManager.session)
                            .ignoresSafeArea()
                    }
                    
                    // Center guide mask
                    GeometryReader { geo in
                        let rect = geo.frame(in: .local)
                        
                        FaceGuideMask()
                            .fill(Color.black.opacity(0.6), style: FillStyle(eoFill: true))
                            .ignoresSafeArea()
                        
                        let width = rect.width * 0.68
                        let height = rect.height * 0.46
                        let ovalRect = CGRect(
                            x: (rect.width - width) / 2,
                            y: (rect.height - height) / 2 - 40,
                            width: width,
                            height: height
                        )
                        
                        Ellipse()
                            .stroke(AppTheme.Colors.primary, style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [8, 6]))
                            .frame(width: width, height: height)
                            .position(x: ovalRect.midX, y: ovalRect.midY)
                        
                        VStack {
                            Spacer()
                            Text("Align face inside guide")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 18)
                                .padding(.vertical, 8)
                                .background(Color.black.opacity(0.55))
                                .cornerRadius(20)
                                .padding(.bottom, 130)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    
                    // Viewfinder control items
                    VStack {
                        HStack {
                            Button {
                                cameraManager.stopSession()
                                dismiss()
                            } label: {
                                Image(systemName: "xmark")
                                    .font(.title3)
                                    .foregroundColor(.white)
                                    .padding(12)
                                    .background(Color.black.opacity(0.4))
                                    .clipShape(Circle())
                            }
                            .padding(.leading, 20)
                            .padding(.top, 16)
                            Spacer()
                        }
                        
                        Spacer()
                        
                        Button {
                            cameraManager.capturePhoto()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 72, height: 72)
                                Circle()
                                    .stroke(Color.white, lineWidth: 3)
                                    .frame(width: 82, height: 82)
                            }
                        }
                        .disabled(cameraManager.isPermissionDenied && !cameraManager.isSimulator)
                        .padding(.bottom, 30)
                    }
                }
            }
        }
        .onAppear {
            cameraManager.checkPermissionAndConfigure()
        }
        .onDisappear {
            cameraManager.stopSession()
        }
        .onChange(of: cameraManager.photoData) { _, data in
            if let data, let uiImage = UIImage(data: data) {
                withAnimation {
                    capturedImage = uiImage
                }
            }
        }
    }
}
