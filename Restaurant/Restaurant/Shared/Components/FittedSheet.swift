import SwiftUI

extension View {
	/// Writes the view's height into `height`, for `fittedSheet(to:)`.
	func measuredHeight(_ height: Binding<CGFloat>) -> some View {
		onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height.wrappedValue = $0 }
	}

	/// Opens a sheet as tall as its content and its Cancel bar, so a short
	/// form doesn't sit on a full screen of blank space. Until the content
	/// is measured, the sheet opens full height.
	func fittedSheet(to contentHeight: CGFloat) -> some View {
		presentationDetents(contentHeight > 0 ? [.height(contentHeight + Metrics.sheetBarHeight)] : [.large])
	}

	/// Lets the content of a scroll view fill at least `height`, so a short
	/// screen can center its content instead of leaving the bottom blank.
	func filling(_ height: CGFloat, alignment: Alignment = .center) -> some View {
		frame(maxWidth: .infinity, minHeight: height, alignment: alignment)
	}
}
