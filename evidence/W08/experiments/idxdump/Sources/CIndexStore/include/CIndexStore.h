#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef struct { const char *data; size_t length; } gis_string_ref;
typedef void *gis_store, *gis_unit_reader, *gis_record_reader, *gis_dependency, *gis_occurrence, *gis_symbol, *gis_relation, *gis_error;
/// Loads libIndexStore.dylib from `path`. Returns 0 on success.
int gis_load(const char *path);
gis_store gis_store_create(const char *path);
void gis_store_units_apply(gis_store, void *ctx, bool (*f)(void *, gis_string_ref));
gis_unit_reader gis_unit_reader_create(gis_store, const char *name);
gis_string_ref gis_unit_main_file(gis_unit_reader);
gis_string_ref gis_unit_module_name(gis_unit_reader);
bool gis_unit_is_system(gis_unit_reader);
void gis_unit_dependencies_apply(gis_unit_reader, void *ctx, bool (*f)(void *, gis_dependency));
unsigned gis_dependency_kind(gis_dependency);
gis_string_ref gis_dependency_name(gis_dependency);
gis_string_ref gis_dependency_filepath(gis_dependency);
gis_string_ref gis_dependency_modulename(gis_dependency);
gis_record_reader gis_record_reader_create(gis_store, const char *name);
void gis_record_occurrences_apply(gis_record_reader, void *ctx, bool (*f)(void *, gis_occurrence));
gis_symbol gis_occurrence_symbol(gis_occurrence);
uint64_t gis_occurrence_roles(gis_occurrence);
void gis_occurrence_line_col(gis_occurrence, unsigned *line, unsigned *col);
void gis_occurrence_relations_apply(gis_occurrence, void *ctx, bool (*f)(void *, gis_relation));
uint64_t gis_symbol_kind(gis_symbol);
uint64_t gis_symbol_subkind(gis_symbol);
uint64_t gis_symbol_language(gis_symbol);
uint64_t gis_symbol_properties(gis_symbol);
gis_string_ref gis_symbol_name(gis_symbol);
gis_string_ref gis_symbol_usr(gis_symbol);
uint64_t gis_relation_roles(gis_relation);
gis_symbol gis_relation_symbol(gis_relation);
