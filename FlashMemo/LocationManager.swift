import Foundation
import CoreLocation
import Combine

// 位置情報を管理するクラス（頭脳）
class LocationManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    
    // 画面側（ContentView）で使いたい緯度と経度
    @Published var latitude: Double = 0.0
    @Published var longitude: Double = 0.0
    
    override init() {
        super.init()
        manager.delegate = self
        // 精度はそこそこ（爆速・省電力重視）
        manager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        // アプリ起動時に位置情報の許可を求めるポップアップを出す
        manager.requestWhenInUseAuthorization()
    }
    
    // 「今すぐ位置情報を1回だけ取って！」と画面から命令されたら動く関数
    func requestLocation() {
        manager.requestLocation()
    }
    
    // 位置情報が新しく取れたときに自動で呼ばれる
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let location = locations.last {
            self.latitude = location.coordinate.latitude
            self.longitude = location.coordinate.longitude
            
            // Xcodeの下のログ画面に、取得した座標を表示する
            print("【位置情報ゲット！】 緯度: \(latitude), 経度: \(longitude)")
        }
    }
    
    // 万が一エラーが起きたときの処理（文字が切れていた部分を直しました！）
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("位置情報の取得に失敗しました: \(error.localizedDescription)")
    }
}
