// Extended SwiftUI surface, enough to typecheck every view in the app.
@_exported import Foundation
@_exported import Observation

public protocol View {
    associatedtype Body: View
    @ViewBuilder var body: Body { get }
}

public struct EmptyView: View {
    public init() {}
    public var body: Never { fatalError() }
}

extension Never: View {
    public var body: Never { fatalError() }
}

extension Optional: View where Wrapped: View {
    public var body: Never { fatalError() }
}

@resultBuilder
public struct ViewBuilder {
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<C: View>(_ c: C) -> C { c }
    public static func buildBlock<C0: View, C1: View>(_ c0: C0, _ c1: C1) -> Tuple2<C0, C1> { Tuple2(c0, c1) }
    public static func buildBlock<C0: View, C1: View, C2: View>(_ c0: C0, _ c1: C1, _ c2: C2) -> Tuple3<C0, C1, C2> { Tuple3(c0, c1, c2) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3) -> Tuple4<C0, C1, C2, C3> { Tuple4(c0, c1, c2, c3) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4) -> Tuple5<C0, C1, C2, C3, C4> { Tuple5(c0, c1, c2, c3, c4) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5) -> Tuple6<C0, C1, C2, C3, C4, C5> { Tuple6(c0, c1, c2, c3, c4, c5) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6) -> Tuple7<C0, C1, C2, C3, C4, C5, C6> { Tuple7(c0, c1, c2, c3, c4, c5, c6) }
    public static func buildBlock<C0: View, C1: View, C2: View, C3: View, C4: View, C5: View, C6: View, C7: View>(_ c0: C0, _ c1: C1, _ c2: C2, _ c3: C3, _ c4: C4, _ c5: C5, _ c6: C6, _ c7: C7) -> Tuple8<C0, C1, C2, C3, C4, C5, C6, C7> { Tuple8(c0, c1, c2, c3, c4, c5, c6, c7) }
    public static func buildIf<C: View>(_ c: C?) -> C? { c }
    public static func buildOptional<C: View>(_ c: C?) -> C? { c }
    public static func buildEither<A: View, B: View>(first: A) -> Either<A, B> { .a(first) }
    public static func buildEither<A: View, B: View>(second: B) -> Either<A, B> { .b(second) }
    public static func buildExpression<V: View>(_ v: V) -> V { v }
    public static func buildFinalResult<V: View>(_ v: V) -> V { v }
}

public enum Either<A: View, B: View>: View {
    case a(A), b(B)
    public var body: Never { fatalError() }
}

public struct Tuple2<A: View, B: View>: View { let a: A; let b: B; public init(_ a: A, _ b: B) { self.a = a; self.b = b }; public var body: Never { fatalError() } }
public struct Tuple3<A: View, B: View, C: View>: View { public init(_ a: A, _ b: B, _ c: C) {}; public var body: Never { fatalError() } }
public struct Tuple4<A: View, B: View, C: View, D: View>: View { public init(_ a: A, _ b: B, _ c: C, _ d: D) {}; public var body: Never { fatalError() } }
public struct Tuple5<A: View, B: View, C: View, D: View, E: View>: View { public init(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E) {}; public var body: Never { fatalError() } }
public struct Tuple6<A: View, B: View, C: View, D: View, E: View, F: View>: View { public init(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F) {}; public var body: Never { fatalError() } }
public struct Tuple7<A: View, B: View, C: View, D: View, E: View, F: View, G: View>: View { public init(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G) {}; public var body: Never { fatalError() } }
public struct Tuple8<A: View, B: View, C: View, D: View, E: View, F: View, G: View, H: View>: View { public init(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H) {}; public var body: Never { fatalError() } }

// MARK: - Property wrappers

@propertyWrapper
public struct Environment<Value> {
    public init(_ keyPath: KeyPath<EnvironmentValues, Value>) { self.wrappedValue = EnvironmentValues()[keyPath: keyPath] }
    public var wrappedValue: Value
}

extension Environment where Value: AnyObject & Observable {
    public init(_ objectType: Value.Type) {
        self.wrappedValue = EnvironmentValues().object(Value.self) as! Value
    }
}

public struct EnvironmentValues {
    public init() {}
    public var dismiss: DismissAction { DismissAction() }
    public var scenePhase: ScenePhase { .active }
    func object<T>(_ t: T.Type) -> AnyObject? { nil }
}

public struct ScenePhase: Equatable, RawRepresentable {
    public var rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let active = ScenePhase(rawValue: 0)
    public static let inactive = ScenePhase(rawValue: 1)
    public static let background = ScenePhase(rawValue: 2)
}

public struct DismissAction {
    public init() {}
    public func callAsFunction() {}
}

@propertyWrapper
@dynamicMemberLookup
public struct Bindable<Value: AnyObject & Observable> {
    public var wrappedValue: Value
    public init(wrappedValue: Value) { self.wrappedValue = wrappedValue }
    public init(_ value: Value) { self.wrappedValue = value }
    public var projectedValue: Bindable<Value> { self }
    public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<Value, Subject>) -> Binding<Subject> {
        Binding(get: { self.wrappedValue[keyPath: keyPath] }, set: { self.wrappedValue[keyPath: keyPath] = $0 })
    }
}

@propertyWrapper
public struct State<Value> {
    private final class Box { var value: Value; init(_ v: Value) { value = v } }
    private let box: Box
    public var wrappedValue: Value {
        get { box.value }
        nonmutating set { box.value = newValue }
    }
    public init(wrappedValue: Value) { self.box = Box(wrappedValue) }
    public var projectedValue: Binding<Value> {
        Binding(get: { self.box.value }, set: { self.box.value = $0 })
    }
}

@propertyWrapper
public struct Binding<Value> {
    private let getter: () -> Value
    private let setter: (Value) -> Void
    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) { self.getter = get; self.setter = set }
    public var wrappedValue: Value {
        get { getter() }
        nonmutating set { setter(newValue) }
    }
    public var projectedValue: Binding<Value> { self }
    public static func constant(_ v: Value) -> Binding<Value> { Binding(get: { v }, set: { _ in }) }
    public func animation(_ a: Animation? = nil) -> Binding<Value> { self }
}

@propertyWrapper
public struct AppStorage<Value> {
    private final class Box { var value: Value; init(_ v: Value) { value = v } }
    private let box: Box
    public var wrappedValue: Value {
        get { box.value }
        nonmutating set { box.value = newValue }
    }
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) { self.box = Box(wrappedValue) }
    public var projectedValue: Binding<Value> {
        Binding(get: { self.box.value }, set: { self.box.value = $0 })
    }
}

// MARK: - Primitives

public struct Text: View {
    public init(_ s: String) {}
    public init(_ k: LocalizedStringKey) {}
    public var body: Never { fatalError() }
}

public struct LocalizedStringKey: ExpressibleByStringLiteral {
    public init(stringLiteral value: String) {}
}

public struct ButtonRole: Equatable {
    public static let destructive = ButtonRole()
    public static let cancel = ButtonRole()
}

public struct Button<Label: View>: View {
    public init(_ titleKey: LocalizedStringKey, role: ButtonRole? = nil, action: @escaping () -> Void) where Label == EmptyView {}
    public init(_ titleKey: LocalizedStringKey, systemImage: String, action: @escaping () -> Void) where Label == EmptyView {}
    public init(action: @escaping () -> Void, @ViewBuilder label: () -> Label) {}
    public var body: Never { fatalError() }
}

public struct Slider<Label: View, ValueLabel: View>: View {
    public init<V>(value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }, minimumValueLabel: ValueLabel, maximumValueLabel: ValueLabel, @ViewBuilder label: () -> Label) where V: BinaryFloatingPoint, V.Stride: BinaryFloatingPoint {}
    public init<V>(value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1, @ViewBuilder label: () -> Label, @ViewBuilder minimumValueLabel: () -> ValueLabel, @ViewBuilder maximumValueLabel: () -> ValueLabel, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V: BinaryFloatingPoint, V.Stride: BinaryFloatingPoint {}
    public var body: Never { fatalError() }
}

extension Slider where Label == EmptyView, ValueLabel == EmptyView {
    public init<V>(value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V: BinaryFloatingPoint, V.Stride: BinaryFloatingPoint {}
}

public struct NavigationStack<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
    public var body: Never { fatalError() }
}

public struct Form<Content: View>: View {
    public init(@ViewBuilder content: () -> Content) {}
    public var body: Never { fatalError() }
}

public struct Section<Content: View, Header: View, Footer: View>: View {
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header, @ViewBuilder footer: () -> Footer) {}
    public var body: Never { fatalError() }
}

extension Section where Header == EmptyView, Footer == EmptyView {
    public init(@ViewBuilder content: () -> Content) {}
}

extension Section where Footer == EmptyView {
    public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header) {}
}

extension Section where Header == EmptyView {
    public init(@ViewBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {}
}

public struct VStack<Content: View>: View {
    public init(alignment: HorizontalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
    public var body: Never { fatalError() }
}

public struct HStack<Content: View>: View {
    public init(alignment: VerticalAlignment = .center, spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {}
    public var body: Never { fatalError() }
}

public struct ZStack<Content: View>: View {
    public init(alignment: Alignment = .center, @ViewBuilder content: () -> Content) {}
    public var body: Never { fatalError() }
}

public struct Alignment: Equatable {
    public static let center = Alignment()
}

public struct HorizontalAlignment: Equatable {
    public static let leading = HorizontalAlignment()
    public static let center = HorizontalAlignment()
    public static let trailing = HorizontalAlignment()
}

public struct VerticalAlignment: Equatable {
    public static let top = VerticalAlignment()
    public static let center = VerticalAlignment()
    public static let bottom = VerticalAlignment()
}

public struct Spacer: View {
    public init(minLength: CGFloat? = nil) {}
    public var body: Never { fatalError() }
}

public struct ForEach<Data: RandomAccessCollection, ID: Hashable, Content: View>: View {
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder content: @escaping (Data.Element) -> Content) {}
    public var body: Never { fatalError() }
}

extension ForEach where ID == Data.Element, Data.Element: Hashable {
    public init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) {}
}

extension ForEach where Data == Range<Int>, ID == Int {
    public init(_ data: Range<Int>, @ViewBuilder content: @escaping (Int) -> Content) {}
}

public struct ToolbarItem<Content: View>: View {
    public init(placement: ToolbarItemPlacement, @ViewBuilder content: () -> Content) {}
    public var body: Never { fatalError() }
}

public struct ToolbarItemPlacement: Equatable {
    public static let confirmationAction = ToolbarItemPlacement()
}

@resultBuilder
public struct ToolbarContentBuilder {
    public static func buildBlock<C: View>(_ c: C) -> C { c }
}

// MARK: - Shapes / colours

public struct Color: View, ShapeStyle, Equatable {
    public init() {}
    public static let black = Color()
    public static let white = Color()
    public static let gray = Color()
    public static let red = Color()
    public static let green = Color()
    public static let blue = Color()
    public init(red: Double, green: Double, blue: Double) {}
    public func opacity(_ v: Double) -> Color { self }
    public func mix(with other: Color, by fraction: Double) -> Color { self }
    public var body: Never { fatalError() }
}

public struct Rectangle: View {
    public init() {}
    public var body: Never { fatalError() }
}

public struct RoundedRectangle: View, Shape {
    public init(cornerRadius: CGFloat) {}
    public var body: Never { fatalError() }
}

public protocol Shape: View {}

extension Shape {
    public func stroke<S: ShapeStyle>(_ s: S, lineWidth: CGFloat) -> some View { self }
}

public struct Gradient: View, ShapeStyle, Equatable {
    public init(colors: [Color]) {}
    public var body: Never { fatalError() }
}

public struct Material: ShapeStyle, Equatable {
    public static let ultraThinMaterial = Material()
}

extension ShapeStyle where Self == Color {
    public static var black: Color { .black }
    public static var white: Color { .white }
    public static var gray: Color { .gray }
}

extension ShapeStyle where Self == Material {
    public static var ultraThinMaterial: Material { .ultraThinMaterial }
}

public protocol ShapeStyle {}

public struct HierarchicalShapeStyle: ShapeStyle, Equatable {
    public static let secondary = HierarchicalShapeStyle()
    public static let primary = HierarchicalShapeStyle()
}

extension ShapeStyle where Self == HierarchicalShapeStyle {
    public static var secondary: HierarchicalShapeStyle { .init() }
    public static var primary: HierarchicalShapeStyle { .init() }
}

// MARK: - Animation

public struct Animation: Equatable {
    public static func bouncy(duration: Double = 0.5, extraBounce: Double = 0) -> Animation { Animation() }
}

public struct Transaction {}

// MARK: - Modifiers

extension View {
    public func font(_ f: Font?) -> some View { self }
    public func foregroundStyle<S: ShapeStyle>(_ s: S) -> some View { self }
    public func monospacedDigit() -> some View { self }
    public func padding(_ v: CGFloat = 0) -> some View { self }
    public func padding(_ edges: Edge.Set, _ v: CGFloat? = nil) -> some View { self }
    public func navigationTitle(_ t: String) -> some View { self }
    public func toolbar<C: View>(@ToolbarContentBuilder content: () -> C) -> some View { self }
    public func onDisappear(perform action: (() -> Void)? = nil) -> some View { self }
    public func onAppear(perform action: (() -> Void)? = nil) -> some View { self }
    public func onChange<V: Equatable>(of value: V, _ action: @escaping () -> Void) -> some View { self }
    public func onChange<V: Equatable>(of value: V, _ action: @escaping (V, V) -> Void) -> some View { self }
    public func sheet<Content: View>(isPresented: Binding<Bool>, onDismiss: (() -> Void)? = nil, @ViewBuilder content: @escaping () -> Content) -> some View { self }
    public func presentationDragIndicator(_ visibility: Visibility) -> some View { self }
    public func environment<T: AnyObject & Observable>(_ object: T?) -> some View { self }
    public func ignoresSafeArea(_ regions: SafeAreaRegions = .all, edges: Edge.Set = .all) -> some View { self }
    public func frame(width: CGFloat? = nil, height: CGFloat? = nil, alignment: Alignment = .center) -> some View { self }
    public func frame(maxHeight: CGFloat? = nil) -> some View { self }
    public func frame(maxWidth: CGFloat? = nil) -> some View { self }
    public func background<V: View>(_ v: V) -> some View { self }
    public func clipShape<S: Shape>(_ s: S) -> some View { self }
    public func overlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: () -> V) -> some View { self }
    public func overlay<V: View>(_ overlay: V, alignment: Alignment = .center) -> some View { self }
    public func border<S: ShapeStyle>(_ s: S, width: CGFloat) -> some View { self }
    public func resizable() -> some View { self }
    public func scaledToFit() -> some View { self }
    public func fill<S: ShapeStyle>(_ s: S) -> some View { self }
    public func foregroundStyle<S: ShapeStyle>(_ s: S, ignoresSafeAreaEdges: Edge.Set = .all) -> some View { self }
    public func gesture<G: Gesture>(_ g: G) -> some View { self }
    public func sensoryFeedback<T: Equatable>(_ feedback: SensoryFeedback, trigger: T) -> some View { self }
    public func pickerStyle<S: PickerStyle>(_ s: S) -> some View { self }
    public func listRowSeparator(_ visibility: Visibility) -> some View { self }
    public func allowsHitTesting(_ enabled: Bool) -> some View { self }
}

public struct Visibility: Equatable {
    public static let visible = Visibility()
    public static let automatic = Visibility()
    public static let hidden = Visibility()
}

public struct SafeAreaRegions: Equatable {
    public static let all = SafeAreaRegions()
    public static let container = SafeAreaRegions()
}

public struct Edge: Equatable {
    public static let top = Edge()
    public static let bottom = Edge()
    public static let leading = Edge()
    public static let trailing = Edge()
}

public struct Edge_Set_Holder {}

extension Edge {
    public struct Set: Equatable, ExpressibleByArrayLiteral {
        public init(arrayLiteral elements: Edge...) {}
        public init() {}
        public static let all = Set()
        public static let horizontal = Set()
        public static let vertical = Set()
        public static let bottom = Set()
        public static let top = Set()
        public static let leading = Set()
        public static let trailing = Set()
    }
}

public typealias EdgeSet = Edge.Set

public struct Font: Equatable {
    public static let caption = Font()
    public static let title = Font()
    public static let title2 = Font()
    public static let title3 = Font()
    public static let body = Font()
}

public protocol PickerStyle {}
public struct MenuPickerStyle: PickerStyle {
    public static let menu = MenuPickerStyle()
}
extension PickerStyle where Self == MenuPickerStyle {
    public static var menu: MenuPickerStyle { .menu }
}

public struct Picker<Label: View, SelectionValue: Hashable, Content: View>: View {
    public init(_ titleKey: LocalizedStringKey, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) where Label == Text {}
    public init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
    public var body: Never { fatalError() }
}

public struct Toggle<Label: View>: View {
    public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) {}
    public var body: Never { fatalError() }
}

extension Toggle where Label == Text {
    public init(_ titleKey: LocalizedStringKey, isOn: Binding<Bool>) {}
}

public struct Menu<Label: View, Content: View>: View {
    public init(@ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {}
    public var body: Never { fatalError() }
}

public struct Image: View {
    public init(systemName: String) {}
    public init(_ name: String) {}
    public var body: Never { fatalError() }
}

public struct Link<Label: View>: View {
    public init(_ titleKey: LocalizedStringKey, destination: URL) where Label == Text {}
    public var body: Never { fatalError() }
}

public struct GeometryReader<Content: View>: View {
    public init(@ViewBuilder content: @escaping (GeometryProxy) -> Content) {}
    public var body: Never { fatalError() }
}

public struct GeometryProxy {
    public var size: CGSize { .zero }
}

public struct SensoryFeedback: Equatable {
    public static let success = SensoryFeedback()
}

// MARK: - Gestures

public struct SpatialEventCollection: Equatable {
    public struct Event: Equatable {
        public struct ID: Hashable, Sendable {
            public let raw: Int
            public init(raw: Int) { self.raw = raw }
        }
        public enum Phase: Equatable, Sendable {
            case active
            case ended
            case cancelled
        }
        public var id: ID
        public var phase: Phase
        public var location: CGPoint
        public init(id: ID, phase: Phase, location: CGPoint) {
            self.id = id
            self.phase = phase
            self.location = location
        }
    }
    public var events: [Event]
    public init(_ events: [Event]) { self.events = events }
    public func makeIterator() -> IndexingIterator<[Event]> { events.makeIterator() }
}

extension SpatialEventCollection: Sequence {}

public protocol Gesture {}

public struct SpatialEventGesture: Gesture {
    public init() {}
    public func onChanged(_ action: @escaping (SpatialEventCollection) -> Void) -> SpatialEventGesture { self }
    public func onEnded(_ action: @escaping (SpatialEventCollection) -> Void) -> SpatialEventGesture { self }
}

extension Gesture {
    public func onChanged(_ action: @escaping (SpatialEventCollection) -> Void) -> Self { self }
    public func onEnded(_ action: @escaping (SpatialEventCollection) -> Void) -> Self { self }
}

// MARK: - Scenes

public protocol Scene {}

public struct WindowGroup<Content: View>: Scene {
    public init(@ViewBuilder content: () -> Content) {}
}

public protocol App {
    associatedtype Body: Scene
    @SceneBuilder var body: Body { get }
}

extension App {
    public static func main() {}
}

@resultBuilder
public struct SceneBuilder {
    public static func buildBlock<C: Scene>(_ c: C) -> C { c }
}
