struct Box {
    var count: Int

    func load(from start: Int) -> Int {
        start + count
    }
}

struct Crate {
    var count: Int

    func load(of size: Int) -> Int {
        size * count
    }
}

let box = Box(count: 2)
let crate = Crate(count: 3)
let first = box.load(from: 1)
let second = crate.load(from: 4)
let both = [box, box].map { $0.load(from: 5) } + [crate.load(from: 6)]
let total: Int = box
