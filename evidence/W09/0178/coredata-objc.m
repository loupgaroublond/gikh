// Task 0178: the same failure with no Swift and no SwiftData: Core Data alone, entity names from argv.
// Build: xcrun clang -fobjc-arc -framework CoreData -framework Foundation -o cd coredata-objc.m
// Run:   ./cd Book Other  (ok);  ./cd Book Öther  (NSUnknownKeyException);  ./cd Böok Other  (ok)
#import <CoreData/CoreData.h>
int main(int argc, const char **argv) { @autoreleasepool {
  NSMutableArray *ents = [NSMutableArray array];
  for (int i = 1; i < argc; i++) {
    NSEntityDescription *e = [NSEntityDescription new]; e.name = [NSString stringWithUTF8String:argv[i]]; e.managedObjectClassName = @"NSManagedObject";
    NSAttributeDescription *a = [NSAttributeDescription new]; a.name = @"n"; a.attributeType = NSInteger64AttributeType; a.optional = YES;
    e.properties = @[a]; [ents addObject:e];
  }
  NSManagedObjectModel *m = [NSManagedObjectModel new]; m.entities = ents;
  NSPersistentStoreCoordinator *psc = [[NSPersistentStoreCoordinator alloc] initWithManagedObjectModel:m];
  NSError *err = nil;
  id st = [psc addPersistentStoreWithType:NSSQLiteStoreType configuration:nil URL:[NSURL fileURLWithPath:@"/dev/null"] options:nil error:&err];
  printf("%s\n", st ? "ok" : [[err description] UTF8String]);
}}
