// The one low-level reader of the compiler's index store (task 0079), shared by W06
// (`CompilerIndex`, docs/a-to-b.md §6.3) and W08 (`IndexStoreReader`, docs/tooling.md §3.2.1).
//
// libIndexStore.dylib ships in the toolchain without a header. This target declares the
// functions Gikh uses with its own types and loads the library at run time with dlopen/dlsym
// (CIndexStore.c): no link-time dependency and no unsafe flags, so a package that depends on Gikh
// (every example app, for the build plugin) can still resolve it. Every `gis_*` function except
// `gis_load` and `gis_is_loaded` requires a successful `gis_load` first.

#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/// A string owned by libIndexStore, valid while the object it came from is alive. Not
/// NUL-terminated.
typedef struct {
    const char *data;
    size_t length;
} gis_string_ref;

typedef void *gis_store;
typedef void *gis_unit_reader;
typedef void *gis_record_reader;
typedef void *gis_dependency;
typedef void *gis_occurrence;
typedef void *gis_symbol;
typedef void *gis_relation;

// MARK: Loading

/// Loads libIndexStore.dylib from `path` and resolves every function below. Returns 0 on
/// success, 1 if dlopen failed, 2 if a symbol is missing. Once it succeeded, later calls return
/// 0 without loading again (whatever `path` is).
int gis_load(const char *path);

/// True after a successful `gis_load`.
bool gis_is_loaded(void);

// MARK: The store

/// Opens the store at `path` (the directory that contains `v5`). On failure returns NULL and
/// copies libIndexStore's error description into `message` (at most `capacity` bytes, always
/// NUL-terminated when `capacity` > 0).
gis_store gis_store_create(const char *path, char *message, size_t capacity);
void gis_store_dispose(gis_store store);
/// Calls `f` with every unit name; `f` returns false to stop. Unit names are not sorted.
void gis_store_units_apply(gis_store store, void *context, bool (*f)(void *, gis_string_ref));

// MARK: Units

/// NULL if the unit cannot be read.
gis_unit_reader gis_unit_reader_create(gis_store store, const char *name);
void gis_unit_reader_dispose(gis_unit_reader reader);
gis_string_ref gis_unit_main_file(gis_unit_reader reader);
gis_string_ref gis_unit_module_name(gis_unit_reader reader);
bool gis_unit_is_system(gis_unit_reader reader);
void gis_unit_dependencies_apply(gis_unit_reader reader, void *context, bool (*f)(void *, gis_dependency));

/// Dependency kinds: 1 unit, 2 record, 3 file.
unsigned gis_dependency_kind(gis_dependency dependency);
gis_string_ref gis_dependency_name(gis_dependency dependency);
gis_string_ref gis_dependency_filepath(gis_dependency dependency);
gis_string_ref gis_dependency_modulename(gis_dependency dependency);

// MARK: Records and occurrences

/// NULL if the record cannot be read.
gis_record_reader gis_record_reader_create(gis_store store, const char *name);
void gis_record_reader_dispose(gis_record_reader reader);
void gis_record_occurrences_apply(gis_record_reader reader, void *context, bool (*f)(void *, gis_occurrence));

gis_symbol gis_occurrence_symbol(gis_occurrence occurrence);
uint64_t gis_occurrence_roles(gis_occurrence occurrence);
/// 1-based line and UTF-8 byte column.
void gis_occurrence_line_col(gis_occurrence occurrence, unsigned *line, unsigned *column);
void gis_occurrence_relations_apply(gis_occurrence occurrence, void *context, bool (*f)(void *, gis_relation));

uint64_t gis_symbol_kind(gis_symbol symbol);
uint64_t gis_symbol_subkind(gis_symbol symbol);
uint64_t gis_symbol_language(gis_symbol symbol);
uint64_t gis_symbol_properties(gis_symbol symbol);
gis_string_ref gis_symbol_name(gis_symbol symbol);
gis_string_ref gis_symbol_usr(gis_symbol symbol);

uint64_t gis_relation_roles(gis_relation relation);
gis_symbol gis_relation_symbol(gis_relation relation);
