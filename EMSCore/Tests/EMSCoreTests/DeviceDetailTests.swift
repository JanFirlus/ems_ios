import XCTest
@testable import EMSCore

final class DeviceDetailTests: XCTestCase {
    func testPower() {
        XCTAssertEqual(120, DeviceDetail.powerW(obj(#"{"apower":120}"#)))
        XCTAssertEqual(1500, DeviceDetail.powerW(obj(#"{"state":"1.5","unit_of_measurement":" kW "}"#)))
        XCTAssertNil(DeviceDetail.powerW(obj(#"{"state":"21","unit_of_measurement":"°C"}"#)))
        XCTAssertEqual("21 °C", DeviceDetail.stateText(obj(#"{"state":"21","unit_of_measurement":"°C"}"#)))
    }

    func testOnOff() {
        XCTAssertEqual(true, DeviceDetail.onOff(obj(#"{"output":true}"#)))
        XCTAssertEqual(false, DeviceDetail.onOff(obj(#"{"ison":false}"#)))
        XCTAssertEqual(true, DeviceDetail.onOff(obj(#"{"state":"on"}"#)))
        XCTAssertNil(DeviceDetail.onOff(obj(#"{"state":"12"}"#)))
    }

    func testText() {
        XCTAssertEqual("1, 2, x", DeviceDetail.text(.array([1, 2, "x"])))
        XCTAssertNil(DeviceDetail.text(.object([:])))
        XCTAssertEqual("3", DeviceDetail.text(3))
    }

    func testHeadlineAndWallbox() {
        let d = obj(#"{"power":2300,"soc":55,"frc":1,"psm":2}"#)
        XCTAssertEqual("55 % · 2300 W", DeviceDetail.headline(d, fmtPower: wattFmt, fmtPercent: { "\(Int($0)) %" }))
        XCTAssertEqual(false, DeviceDetail.wallboxReleased(d))
        XCTAssertEqual(3, DeviceDetail.wallboxPhases(d))
        XCTAssertEqual(true, DeviceDetail.wallboxReleased(obj(#"{"alw":true}"#)))
    }
}
