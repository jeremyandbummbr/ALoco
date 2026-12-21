import CoreLocation
import Foundation
@main struct Tests {
    static func main() {
        for text in ["nan,3","0,inf","-91,0","90,-181","0,0,1",",0","Seattle","0,1,"] {
            precondition(Place.parse(text) == nil)
        }
        let a = Place.parse(" 47.60, -122.30 ")!
        precondition(a.lon == -122.3 && a.lat == 47.6)
        precondition(Place.parse("-90,180") != nil)
        precondition(Track([]).point(at:0) == nil)
        let b = Place.parse("47.60,-122.31")!
        let route = Track([a.coordinate,a.coordinate,b.coordinate])
        precondition(route.point(at:-10)?.longitude == a.lon)
        precondition(route.point(at:route.distance+1)?.longitude == b.lon)
        precondition(abs(route.point(at:route.distance/2)!.longitude + 122.305) < 0.00001)
        let wrap = Track([Place.parse("0,179")!.coordinate,Place.parse("0,-179")!.coordinate])
        precondition(abs(wrap.point(at:wrap.distance/2)!.longitude) == 180)
        precondition(LinkError.message("Local tunnel","Os error 61").detail.contains("refused"))
        print("Flight tests passed")
    }
}
