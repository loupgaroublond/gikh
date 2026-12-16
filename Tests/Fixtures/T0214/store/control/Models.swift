import _גיך_דאַטן

@״מאָדעל
final class Author {
    var name: ״שטריקל
    @Relationship(deleteRule: .cascade, inverse: \Book.author) var books: [Book] = []
    init(דער־נאָמען: ״שטריקל) {
        self.name = דער־נאָמען
    }
}

@״מאָדעל
final class Book {
    var title: ״שטריקל
    var pageCount: ״גאַנץ
    var author: Author?
    init(דער־טיטל: ״שטריקל, די־זײַט־צאָל: ״גאַנץ) {
        self.title = דער־טיטל
        self.pageCount = די־זײַט־צאָל
    }
}

typealias ״מחבר = Author
typealias ״בוך = Book
