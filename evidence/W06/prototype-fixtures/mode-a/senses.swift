struct Door {
    var isOpen = false

    mutating func open() {
        isOpen = true
    }
}

var door = Door()
door.open()
let openDoors = [door].filter { $0.isOpen }
