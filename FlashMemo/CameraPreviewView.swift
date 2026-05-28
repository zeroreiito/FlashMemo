import SwiftUI
import AVFoundation
import Combine

// カメラのプレビュー映像をSwiftUIの画面に映し出すためのパーツ
struct CameraPreviewView: UIViewRepresentable {
    @ObservedObject var cameraManager: CameraManager
    
    func makeUIView(context: Context) -> UIView {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        
        // カメラの映像を描画するレイヤーを設定
        cameraManager.previewLayer.frame = view.bounds
        cameraManager.previewLayer.videoGravity = .resizeAspectFill // ★タイポを修正しました！
        view.layer.addSublayer(cameraManager.previewLayer)
        
        // カメラの起動（裏でキャプチャを開始）
        cameraManager.startSession()
        
        return view
    }
    
    func updateUIView(_ uiView: UIView, context: Context) {
        // 画面が更新されたときの処理（今回は何もしなくてOK）
    }
}

// カメラの挙動を管理するクラス
class CameraManager: NSObject, ObservableObject {
    var session = AVCaptureSession()
    var previewLayer = AVCaptureVideoPreviewLayer()
    private let output = AVCapturePhotoOutput()
    
    override init() {
        super.init()
        previewLayer.session = session
        setupCamera()
    }
    
    private func setupCamera() {
        // 背面カメラを取得
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back) else {
            print("カメラデバイスが見つかりません（シミュレータの場合は正常です）")
            return
        }
        
        do {
            let input = try AVCaptureDeviceInput(device: device)
            if session.canAddInput(input) { session.addInput(input) }
            if session.canAddOutput(output) { session.addOutput(output) }
        } catch {
            print("カメラの初期化に失敗しました: \(error.localizedDescription)")
        }
    }
    
    func startSession() {
        if !session.isRunning {
            // カメラの起動は重いため裏の糸（バックグラウンド）で実行
            DispatchQueue.global(qos: .background).async {
                self.session.startRunning()
            }
        }
    }
}
