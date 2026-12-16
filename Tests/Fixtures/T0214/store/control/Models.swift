import _גיך_דאַטן

@״מאָדעל
final class Author {
    var name: ״שטריקל; var נאָמען: ״שטריקל { get { name } set { name = newValue } }
    @Relationship(deleteRule: .cascade, inverse: \Book.author) var books: [Book] = []; var ביכער: [Book] { get { books } set { books = newValue } }
    init(דער־נאָמען: ״שטריקל) {
        self.name = דער־נאָמען
    }
}

@״מאָדעל
final class Book {
    var title: ״שטריקל; var טיטל: ״שטריקל { get { title } set { title = newValue } }
    var pageCount: ״גאַנץ; var זײַט־צאָל: ״גאַנץ { get { pageCount } set { pageCount = newValue } }
    var author: Author?; var מחבר: Author? { get { author } set { author = newValue } }
    init(דער־טיטל: ״שטריקל, די־זײַט־צאָל: ״גאַנץ) {
        self.title = דער־טיטל
        self.pageCount = די־זײַט־צאָל
    }
}

typealias ״מחבר = Author
typealias ״בוך = Book
