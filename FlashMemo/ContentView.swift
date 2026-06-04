import SwiftUI
import UIKit

struct ContentView: View {
    @State private var isProcessing = false
    
    // 位置情報とカメラの頭脳を画面に持たせる
    @StateObject private var locationManager = LocationManager()
    @StateObject private var cameraManager = CameraManager()
    
    var body: some View {
        ZStack {
            // 1. 背景：さっき作ったカメラプレビューを画面いっぱいに表示
            CameraPreviewView(cameraManager: cameraManager)
                .ignoresSafeArea()
            
            // 2. 上部：取得した位置情報を薄く表示するエリア（デバッグ用）
            VStack {
                if locationManager.latitude != 0.0 {
                    Text("📍 記録座標: \(locationManager.latitude, specifier: "%.4f"), \(locationManager.longitude, specifier: "%.4f")")
                        .foregroundColor(.green)
                        .font(.subheadline)
                        .bold()
                        .padding(8)
                        .background(Color.black.opacity(0.6))
                        .cornerRadius(10)
                        .padding(.top, 20)
                }
                Spacer()
            }
            
            // 3. 下部：スタンプボタンの配置
            VStack {
                Spacer()
                
                if isProcessing {
                    // 保存中のグルグル
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        .scaleEffect(2)
                        .transition(.opacity)
                } else {
                    // 3つの爆速スタンプボタン
                    HStack(spacing: 30) {
                        StampButton(emoji: "🔥", label: "また来る") { triggerSave(stamp: "🔥") }
                        StampButton(emoji: "✨", label: "お気に入り") { triggerSave(stamp: "✨") }
                        StampButton(emoji: "💤", label: "あとで見る") { triggerSave(stamp: "💤") }
                    }
                    .padding(.bottom, 50)
                    .transition(.move(edge: .bottom))
                }
            }
        }
        .animation(.easeInOut, value: isProcessing)
    }
    
    // スタンプが押された時の処理
    func triggerSave(stamp: String) {
        // 触覚フィードバック（iPhoneをブルッと震わせる）
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        isProcessing = true
        
        // スタンプが押された瞬間に位置情報を取得！
        locationManager.requestLocation()
        
        //同時に高速シャッターを切る
        cameraManager.takePhoto()
        
        print("【爆速保存】スタンプ: \(stamp)")
        
        // 0.8秒後にグルグルを解除してボタンを戻す
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            isProcessing = false
        }
    }
}

// ボタンの見た目を共通化するパーツ
struct StampButton: View {
    let emoji: String
    let label: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Text(emoji)
                    .font(.system(size: 50))
                Text(label)
                    .font(.caption)
                    .bold()
                    .foregroundColor(.white)
            }
            .frame(width: 90, height: 90)
            .background(Color.black.opacity(0.4)) // カメラ映像の上で見やすいように半透明の黒
            .cornerRadius(20)
            .shadow(radius: 5)
        }
    }
}
