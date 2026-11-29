// libIndexStore through dlopen/dlsym (see include/CIndexStore.h). The function types are those of
// the C API in the toolchain (indexstore.h of swiftlang/llvm-project, which the toolchain does not
// ship), written with this target's own type names.

#include "CIndexStore.h"
#include <dlfcn.h>
#include <string.h>

typedef void *gis_error;

#define FN(ret, name, ...) static ret (*p_##name)(__VA_ARGS__);
FN(const char *, indexstore_error_get_description, gis_error)
FN(void, indexstore_error_dispose, gis_error)
FN(gis_store, indexstore_store_create, const char *, gis_error *)
FN(void, indexstore_store_dispose, gis_store)
FN(bool, indexstore_store_units_apply_f, gis_store, unsigned, void *, bool (*)(void *, gis_string_ref))
FN(gis_unit_reader, indexstore_unit_reader_create, gis_store, const char *, gis_error *)
FN(void, indexstore_unit_reader_dispose, gis_unit_reader)
FN(gis_string_ref, indexstore_unit_reader_get_main_file, gis_unit_reader)
FN(gis_string_ref, indexstore_unit_reader_get_module_name, gis_unit_reader)
FN(bool, indexstore_unit_reader_is_system_unit, gis_unit_reader)
FN(bool, indexstore_unit_reader_dependencies_apply_f, gis_unit_reader, void *, bool (*)(void *, gis_dependency))
FN(unsigned, indexstore_unit_dependency_get_kind, gis_dependency)
FN(gis_string_ref, indexstore_unit_dependency_get_name, gis_dependency)
FN(gis_string_ref, indexstore_unit_dependency_get_filepath, gis_dependency)
FN(gis_string_ref, indexstore_unit_dependency_get_modulename, gis_dependency)
FN(gis_record_reader, indexstore_record_reader_create, gis_store, const char *, gis_error *)
FN(void, indexstore_record_reader_dispose, gis_record_reader)
FN(bool, indexstore_record_reader_occurrences_apply_f, gis_record_reader, void *, bool (*)(void *, gis_occurrence))
FN(gis_symbol, indexstore_occurrence_get_symbol, gis_occurrence)
FN(uint64_t, indexstore_occurrence_get_roles, gis_occurrence)
FN(void, indexstore_occurrence_get_line_col, gis_occurrence, unsigned *, unsigned *)
FN(bool, indexstore_occurrence_relations_apply_f, gis_occurrence, void *, bool (*)(void *, gis_relation))
FN(uint64_t, indexstore_symbol_get_kind, gis_symbol)
FN(uint64_t, indexstore_symbol_get_subkind, gis_symbol)
FN(uint64_t, indexstore_symbol_get_language, gis_symbol)
FN(uint64_t, indexstore_symbol_get_properties, gis_symbol)
FN(gis_string_ref, indexstore_symbol_get_name, gis_symbol)
FN(gis_string_ref, indexstore_symbol_get_usr, gis_symbol)
FN(uint64_t, indexstore_symbol_relation_get_roles, gis_relation)
FN(gis_symbol, indexstore_symbol_relation_get_symbol, gis_relation)

static bool loaded = false;

#define LOAD(name) if (!(p_##name = dlsym(h, #name))) return 2;
int gis_load(const char *path) {
    if (loaded) return 0;
    void *h = dlopen(path, RTLD_NOW | RTLD_LOCAL);
    if (!h) return 1;
    LOAD(indexstore_error_get_description) LOAD(indexstore_error_dispose)
    LOAD(indexstore_store_create) LOAD(indexstore_store_dispose) LOAD(indexstore_store_units_apply_f)
    LOAD(indexstore_unit_reader_create) LOAD(indexstore_unit_reader_dispose)
    LOAD(indexstore_unit_reader_get_main_file) LOAD(indexstore_unit_reader_get_module_name)
    LOAD(indexstore_unit_reader_is_system_unit) LOAD(indexstore_unit_reader_dependencies_apply_f)
    LOAD(indexstore_unit_dependency_get_kind) LOAD(indexstore_unit_dependency_get_name)
    LOAD(indexstore_unit_dependency_get_filepath) LOAD(indexstore_unit_dependency_get_modulename)
    LOAD(indexstore_record_reader_create) LOAD(indexstore_record_reader_dispose)
    LOAD(indexstore_record_reader_occurrences_apply_f) LOAD(indexstore_occurrence_get_symbol)
    LOAD(indexstore_occurrence_get_roles) LOAD(indexstore_occurrence_get_line_col)
    LOAD(indexstore_occurrence_relations_apply_f) LOAD(indexstore_symbol_get_kind)
    LOAD(indexstore_symbol_get_subkind) LOAD(indexstore_symbol_get_language)
    LOAD(indexstore_symbol_get_properties) LOAD(indexstore_symbol_get_name) LOAD(indexstore_symbol_get_usr)
    LOAD(indexstore_symbol_relation_get_roles) LOAD(indexstore_symbol_relation_get_symbol)
    loaded = true;
    return 0;
}

bool gis_is_loaded(void) { return loaded; }

static void copy_error(gis_error error, char *message, size_t capacity) {
    if (capacity == 0) {
        if (error) p_indexstore_error_dispose(error);
        return;
    }
    message[0] = 0;
    if (!error) return;
    const char *description = p_indexstore_error_get_description(error);
    if (description) {
        strncpy(message, description, capacity - 1);
        message[capacity - 1] = 0;
    }
    p_indexstore_error_dispose(error);
}

gis_store gis_store_create(const char *path, char *message, size_t capacity) {
    gis_error e = 0;
    gis_store store = p_indexstore_store_create(path, &e);
    if (!store) copy_error(e, message, capacity);
    else if (e) p_indexstore_error_dispose(e);
    return store;
}
void gis_store_dispose(gis_store s) { p_indexstore_store_dispose(s); }
void gis_store_units_apply(gis_store s, void *c, bool (*f)(void *, gis_string_ref)) {
    p_indexstore_store_units_apply_f(s, 0, c, f);
}

gis_unit_reader gis_unit_reader_create(gis_store s, const char *n) {
    gis_error e = 0;
    gis_unit_reader r = p_indexstore_unit_reader_create(s, n, &e);
    if (e) p_indexstore_error_dispose(e);
    return r;
}
void gis_unit_reader_dispose(gis_unit_reader r) { p_indexstore_unit_reader_dispose(r); }
gis_string_ref gis_unit_main_file(gis_unit_reader r) { return p_indexstore_unit_reader_get_main_file(r); }
gis_string_ref gis_unit_module_name(gis_unit_reader r) { return p_indexstore_unit_reader_get_module_name(r); }
bool gis_unit_is_system(gis_unit_reader r) { return p_indexstore_unit_reader_is_system_unit(r); }
void gis_unit_dependencies_apply(gis_unit_reader r, void *c, bool (*f)(void *, gis_dependency)) {
    p_indexstore_unit_reader_dependencies_apply_f(r, c, f);
}
unsigned gis_dependency_kind(gis_dependency d) { return p_indexstore_unit_dependency_get_kind(d); }
gis_string_ref gis_dependency_name(gis_dependency d) { return p_indexstore_unit_dependency_get_name(d); }
gis_string_ref gis_dependency_filepath(gis_dependency d) { return p_indexstore_unit_dependency_get_filepath(d); }
gis_string_ref gis_dependency_modulename(gis_dependency d) { return p_indexstore_unit_dependency_get_modulename(d); }

gis_record_reader gis_record_reader_create(gis_store s, const char *n) {
    gis_error e = 0;
    gis_record_reader r = p_indexstore_record_reader_create(s, n, &e);
    if (e) p_indexstore_error_dispose(e);
    return r;
}
void gis_record_reader_dispose(gis_record_reader r) { p_indexstore_record_reader_dispose(r); }
void gis_record_occurrences_apply(gis_record_reader r, void *c, bool (*f)(void *, gis_occurrence)) {
    p_indexstore_record_reader_occurrences_apply_f(r, c, f);
}

gis_symbol gis_occurrence_symbol(gis_occurrence o) { return p_indexstore_occurrence_get_symbol(o); }
uint64_t gis_occurrence_roles(gis_occurrence o) { return p_indexstore_occurrence_get_roles(o); }
void gis_occurrence_line_col(gis_occurrence o, unsigned *l, unsigned *c) { p_indexstore_occurrence_get_line_col(o, l, c); }
void gis_occurrence_relations_apply(gis_occurrence o, void *c, bool (*f)(void *, gis_relation)) {
    p_indexstore_occurrence_relations_apply_f(o, c, f);
}
uint64_t gis_symbol_kind(gis_symbol s) { return p_indexstore_symbol_get_kind(s); }
uint64_t gis_symbol_subkind(gis_symbol s) { return p_indexstore_symbol_get_subkind(s); }
uint64_t gis_symbol_language(gis_symbol s) { return p_indexstore_symbol_get_language(s); }
uint64_t gis_symbol_properties(gis_symbol s) { return p_indexstore_symbol_get_properties(s); }
gis_string_ref gis_symbol_name(gis_symbol s) { return p_indexstore_symbol_get_name(s); }
gis_string_ref gis_symbol_usr(gis_symbol s) { return p_indexstore_symbol_get_usr(s); }
uint64_t gis_relation_roles(gis_relation r) { return p_indexstore_symbol_relation_get_roles(r); }
gis_symbol gis_relation_symbol(gis_relation r) { return p_indexstore_symbol_relation_get_symbol(r); }
