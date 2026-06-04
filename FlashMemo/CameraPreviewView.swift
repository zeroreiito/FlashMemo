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
    
    // ★撮影した写真データを一時的に保存しておく箱（Publishedなので変更が通知されます）
    @Published var capturedImageData: Data? = nil
    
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
            if session.canAddOutput(output) {
                session.addOutput(output)
                //高速シャッター（タイムラグ最小化）のためのApple推奨設定
                output.maxPhotoDimensions = CMVideoDimensions(width: 1920, height: 1080)
            }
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
    
    //高速シャッターを切る関数
    func takePhoto() {
        // 1. レンズと出力口を繋ぐ「導線（Connection）」が本当に存在するかチェックする（安全弁）
        guard let connection = output.connection(with: .video), connection.isActive, connection.isEnabled else {
            print("⚠️ カメラの接続が準備できていません（シミュレータ、または起動直後のため）。写真キャプチャをスキップします。")
                
            // 【シミュレータ対策】ダミーの画像データを入れてテストを進められるようにする
            //（KAN-12の通信テスト等で役立ちます）
            #if targetEnvironment(simulator)
            print("💡 シミュレータ環境のため、ダミーデータをセットします。")
            self.capturedImageData = "dummy_image_data".data(using: .utf8)
            #endif
                
            return // 接続がないので、ここで処理を安全に終了させる（アプリが落ちるのを防ぐ）
        }
            
        // 2. 導線がバッチリ生きていれば、安心してシャッターを切る
        let settings = AVCapturePhotoSettings()
        print("【シャッター】パシャリ！")
        output.capturePhoto(with: settings, delegate: self)
    }
}

// ★【新ルール】写真撮影が完了したときの通知を受け取る拡張（デリゲート）
extension CameraManager: AVCapturePhotoCaptureDelegate {
    
    // iPhoneが写真を撮り終わると、全自動でこの関数が呼び出される
    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        if let error = error {
            print("写真の撮影に失敗しました: \(error.localizedDescription)")
            return
        }
        
        // 撮影された写真を「Data型（バイナリデータ）」として取り出す
        guard let imageData = photo.fileDataRepresentation() else {
            print("写真データの変換に失敗しました")
            return
        }
        
        // メインスレッド（画面側）で安全にデータを箱にしまう
        DispatchQueue.main.async {
            self.capturedImageData = imageData
            print("【写真キャプチャ成功！】データサイズ: \(imageData.count) バイト")
        }
    }
}
