struct Circle: Shape {
    var body: Int { 2 }
}
func take(x: some Shape) -> Int { x.body }
print(Circle().body)
print(take(x: Circle()))
let h = Holder(name: "n")
print(h[keyPath: \.name])
