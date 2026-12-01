// Task 0141 fixture: the uses, in another file than the declarations.
import SwiftUI

func fonts() -> [Font] { [Font.title, Font.body, Font.caption, Font.recipe] }
func places() -> (Calendar, FileManager, URLSession) { (Calendar.current, FileManager.default, URLSession.shared) }
