import Charts
import SwiftUI

/// Every gear on a shared vertical scale, with one column for each chainring.
struct GearChart: View {
    let bikes: [Drivetrain]
    let metric: GearMetric
    let showsToothLabels: Bool
    let flagsCrossChaining: Bool
    let connectsRingSteps: Bool
    @Binding var selectedGearID: Gear.ID?

    /// The least distance between two dots in a column that keeps their tooth counts apart.
    @ScaledMetric(relativeTo: .caption2) private var minimumGearSpacing = 14.0
    /// Where the plot is on screen, so the fixed column labels line up with it.
    @State private var plotSpan = PlotSpan()

    private static let bikeGap = 0.5
    private static let minimumColumnWidth = 36.0
    private static let axisAllowance = 80.0
    private static let coordinateSpace = "gearChart"
    /// Taller charts than this can't be drawn reliably.
    private static let maximumHeight = 5000.0
    private static let axisMarksPerScreen = 10.0
    private static let maximumAxisMarks = 100.0
    private static let tapRadius = 44.0
    private static let rangeTint = 0.06

    fileprivate struct Column: Identifiable {
        let slot: BikeSlot
        let ring: Drivetrain.Ring
        let position: Double
        let color: Color
        var id: String { "\(slot.rawValue)\(ring.teeth)" }
    }

    fileprivate struct PlotSpan: Equatable {
        var minX = 0.0
        var width = 0.0
    }

    var body: some View {
        let columns = makeColumns()
        let columnUnits = (columns.last?.position ?? 0) + 1

        // The labels sit above the scroll view, not inside it. They stay in view, and the scroll
        // view doesn't touch the top bar, so it doesn't add the bar's space to the chart.
        VStack(spacing: 4) {
            ColumnLabels(columns: columns, columnUnits: columnUnits, plotSpan: $plotSpan)
            GeometryReader { area in
                if area.size.width > 0, area.size.height > 0 {
                    let width = max(area.size.width, columnUnits * Self.minimumColumnWidth + Self.axisAllowance)
                    let height = chartHeight(available: area.size.height)

                    // Sideways scrolling only happens with more chainrings than fit.
                    ScrollView(width > area.size.width ? [.horizontal, .vertical] : .vertical) {
                        chart(columns, columnUnits: columnUnits, height: height, visibleHeight: area.size.height)
                            .padding(.horizontal)
                            .frame(width: width, height: height)
                    }
                    .defaultScrollAnchor(.topLeading)
                    .scrollBounceBehavior(.basedOnSize, axes: [.horizontal, .vertical])
                }
            }
        }
        .coordinateSpace(.named(Self.coordinateSpace))
    }

    // MARK: Layout

    private func makeColumns() -> [Column] {
        var columns: [Column] = []
        for bike in bikes {
            let start = columns.last.map { $0.position + 1 + Self.bikeGap } ?? 0
            for (index, ring) in bike.rings.enumerated() {
                columns.append(Column(
                    slot: bike.slot, ring: ring,
                    position: start + Double(index),
                    color: bike.slot.ringColor(at: index)
                ))
            }
        }
        return columns
    }

    /// From the lowest gear to the highest. `edgePadding` keeps both clear of the edges.
    private var scale: ClosedRange<Double> {
        let lowest = bikes.map { $0.lowest.value(metric) }.min() ?? 0
        let highest = bikes.map { $0.highest.value(metric) }.max() ?? 1
        return highest > lowest ? lowest...highest : max(0, lowest - 0.5)...(highest + 0.5)
    }

    /// Room above the highest gear and below the lowest for a whole dot, ring and tooth count.
    private var edgePadding: Double { minimumGearSpacing }

    private var scaleLength: Double { scale.upperBound - scale.lowerBound }

    /// Fills the screen, or grows until the two closest gears in any column are far enough apart.
    private func chartHeight(available: Double) -> Double {
        let gaps = bikes.flatMap(\.rings).flatMap { ring in
            zip(ring.gears, ring.gears.dropFirst()).map { $1.value(metric) - $0.value(metric) }
        }
        guard let smallestGap = gaps.min(), smallestGap > 0 else { return available }
        let needed = minimumGearSpacing * scaleLength / smallestGap + 2 * edgePadding + minimumGearSpacing
        return max(available, min(needed, Self.maximumHeight))
    }

    /// Every gear, unless the height limit was reached. Then labels that would overlap are left out.
    private func labelledGears(in ring: Drivetrain.Ring, height: Double) -> Set<Gear.ID> {
        let pointsPerUnit = (height - 2 * edgePadding - minimumGearSpacing) / scaleLength
        var labelled: Set<Gear.ID> = []
        var previous: Double?
        for gear in ring.gears {
            let value = gear.value(metric)
            if let previous, (value - previous) * pointsPerUnit < minimumGearSpacing - 0.01 { continue }
            labelled.insert(gear.id)
            previous = value
        }
        return labelled
    }

    // MARK: Chart

    private func chart(_ columns: [Column], columnUnits: Double, height: Double, visibleHeight: Double) -> some View {
        Chart {
            backgrounds(columns)
            ForEach(columns) { column in
                track(column)
                gears(column, labelled: showsToothLabels ? labelledGears(in: column.ring, height: height) : [])
            }
        }
        .chartXScale(domain: -0.5...(columnUnits - 0.5))
        .chartYScale(domain: scale, range: .plotDimension(padding: edgePadding))
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(
                position: .leading,
                values: .automatic(desiredCount: axisMarkCount(height: height, visibleHeight: visibleHeight))
            ) { mark in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                AxisValueLabel {
                    if let value = mark.as(Double.self) {
                        Text(axisLabel(value))
                    }
                }
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame {
                    let frame = geometry[anchor]
                    let span = PlotSpan(
                        minX: geometry.frame(in: .named(Self.coordinateSpace)).minX + frame.minX,
                        width: frame.width
                    )
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            let point = CGPoint(x: location.x - frame.minX, y: location.y - frame.minY)
                            selectedGearID = nearestGear(to: point, columns: columns, proxy: proxy)
                        }
                        .onChange(of: span, initial: true) { _, span in
                            plotSpan = span
                        }
                        .accessibilityHidden(true)
                }
            }
        }
    }

    /// About 10 marks for each visible screen of chart. SwiftUI can lay the chart out before the
    /// screen has a size, so a height of zero counts as one screen, and the total is always capped.
    private func axisMarkCount(height: Double, visibleHeight: Double) -> Int {
        let screens = visibleHeight > 0 ? max(1, height / visibleHeight) : 1
        return Int(min(Self.axisMarksPerScreen * screens, Self.maximumAxisMarks))
    }

    private func axisLabel(_ value: Double) -> String {
        let number = FloatingPointFormatStyle<Double>(locale: Locale(identifier: "en_US_POSIX"))
            .precision(.fractionLength(0...3))
        return value.formatted(number) + metric.unit
    }

    /// A tinted block behind each bike's range, and a line between the two bikes.
    @ChartContentBuilder
    private func backgrounds(_ columns: [Column]) -> some ChartContent {
        ForEach(bikes, id: \.slot) { bike in
            let positions = columns.filter { $0.slot == bike.slot }.map(\.position)
            if let first = positions.first, let last = positions.last {
                RectangleMark(
                    xStart: .value("First chainring", first - 0.5),
                    xEnd: .value("Last chainring", last + 0.5),
                    yStart: .value("Lowest", bike.lowest.value(metric)),
                    yEnd: .value("Highest", bike.highest.value(metric))
                )
                .foregroundStyle(bike.slot.color.opacity(Self.rangeTint))
                .cornerRadius(8)
                .accessibilityHidden(true)
            }
        }
        if bikes.count == 2, let firstB = columns.first(where: { $0.slot == .b }) {
            RuleMark(x: .value("Divider", firstB.position - 0.5 - Self.bikeGap / 2))
                .foregroundStyle(Color.secondary)
                .lineStyle(StrokeStyle(lineWidth: 1))
                .accessibilityHidden(true)
        }
    }

    @ChartContentBuilder
    private func track(_ column: Column) -> some ChartContent {
        RuleMark(x: .value("Chainring", column.position))
            .foregroundStyle(Color(.separator))
            .lineStyle(StrokeStyle(lineWidth: 1.5))
            .accessibilityHidden(true)

        if connectsRingSteps, column.ring.gears.count > 1,
           let first = column.ring.gears.first, let last = column.ring.gears.last {
            RuleMark(
                x: .value("Chainring", column.position),
                yStart: .value("Easiest", first.value(metric)),
                yEnd: .value("Hardest", last.value(metric))
            )
            .foregroundStyle(column.color.opacity(0.45))
            .lineStyle(StrokeStyle(lineWidth: 3.5))
            .accessibilityHidden(true)
        }
    }

    @ChartContentBuilder
    private func gears(_ column: Column, labelled: Set<Gear.ID>) -> some ChartContent {
        ForEach(column.ring.gears) { gear in
            let x = PlottableValue.value("Chainring", column.position)
            let y = PlottableValue.value(metric.name, gear.value(metric))

            if flagsCrossChaining && gear.isCrossChained {
                PointMark(x: x, y: y)
                    .symbol { CrossChainRing().frame(width: 16, height: 16) }
                    .accessibilityHidden(true)
            }
            if gear.id == selectedGearID {
                PointMark(x: x, y: y)
                    .symbol { Circle().strokeBorder(.primary, lineWidth: 2.5).frame(width: 18, height: 18) }
                    .accessibilityHidden(true)
            }
            PointMark(x: x, y: y)
                .symbolSize(CGSize(width: 10, height: 10))
                .foregroundStyle(column.color)
                .annotation(
                    position: .trailing, alignment: .center, spacing: 7,
                    overflowResolution: .init(x: .disabled, y: .disabled)
                ) {
                    if labelled.contains(gear.id) {
                        Text("\(gear.cog)")
                            .font(.caption2.weight(.semibold).monospacedDigit())
                            .background { labelBackground(column.slot) }
                    }
                }
                .accessibilityLabel("\(gear.id.slot.title): \(gear.combo)T")
                .accessibilityValue(metric.format(gear.value(metric)))
        }
    }

    /// Hides the scale line behind a tooth count, matching the tint around it.
    private func labelBackground(_ slot: BikeSlot) -> some View {
        Rectangle()
            .fill(.background)
            .overlay(slot.color.opacity(Self.rangeTint))
    }

    // MARK: Selection

    /// Nil when the tap isn't near any gear, which clears the selection.
    private func nearestGear(to point: CGPoint, columns: [Column], proxy: ChartProxy) -> Gear.ID? {
        var nearest: (id: Gear.ID, distance: Double)?
        for column in columns {
            guard let x = proxy.position(forX: column.position) else { continue }
            for gear in column.ring.gears {
                guard let y = proxy.position(forY: gear.value(metric)) else { continue }
                let distance = hypot(x - point.x, y - point.y)
                if distance <= Self.tapRadius, distance < nearest?.distance ?? .infinity {
                    nearest = (gear.id, distance)
                }
            }
        }
        return nearest?.id
    }
}

/// The bike and tooth count above each column. They follow the chart when it scrolls sideways.
private struct ColumnLabels: View {
    let columns: [GearChart.Column]
    let columnUnits: Double
    @Binding var plotSpan: GearChart.PlotSpan

    var body: some View {
        Text("Bike A\n50T")
            .font(.caption.bold())
            .hidden()
            .frame(maxWidth: .infinity)
            .overlay {
                GeometryReader { area in
                    if plotSpan.width > 0 {
                        let columnWidth = plotSpan.width / columnUnits
                        ForEach(columns) { column in
                            VStack(spacing: 0) {
                                Text(column.slot.title)
                                    .foregroundStyle(column.slot.color)
                                Text("\(column.ring.teeth)T")
                            }
                            .font(.caption.bold())
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(width: columnWidth)
                            .position(
                                x: plotSpan.minX + (column.position + 0.5) * columnWidth,
                                y: area.size.height / 2
                            )
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
            .padding(.top, 4)
    }
}

/// The dashed amber ring that flags cross-chaining.
struct CrossChainRing: View {
    var body: some View {
        Circle()
            .strokeBorder(Color(.crossChain), style: StrokeStyle(lineWidth: 1.8, dash: [2.5, 2]))
    }
}
