#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef void *indexstore_error_t;
typedef void *indexstore_store_t;
typedef void *indexstore_unit_reader_t;
typedef void *indexstore_unit_dependency_t;
typedef void *indexstore_record_reader_t;
typedef void *indexstore_occurrence_t;
typedef void *indexstore_symbol_t;
typedef struct { const char *data; size_t length; } indexstore_string_ref_t;
typedef const char *(*fn_error_get_description)(indexstore_error_t);
typedef indexstore_store_t (*fn_store_create)(const char *, indexstore_error_t *);
typedef bool (*fn_store_units_apply_f)(indexstore_store_t, unsigned, void *, bool (*)(void *, indexstore_string_ref_t));
typedef indexstore_unit_reader_t (*fn_unit_reader_create)(indexstore_store_t, const char *, indexstore_error_t *);
typedef indexstore_string_ref_t (*fn_unit_reader_get_string)(indexstore_unit_reader_t);
typedef bool (*fn_unit_reader_dependencies_apply_f)(indexstore_unit_reader_t, void *, bool (*)(void *, indexstore_unit_dependency_t));
typedef int (*fn_unit_dependency_get_kind)(indexstore_unit_dependency_t);
typedef indexstore_string_ref_t (*fn_unit_dependency_get_string)(indexstore_unit_dependency_t);
typedef indexstore_record_reader_t (*fn_record_reader_create)(indexstore_store_t, const char *, indexstore_error_t *);
typedef bool (*fn_record_reader_occurrences_apply_f)(indexstore_record_reader_t, void *, bool (*)(void *, indexstore_occurrence_t));
typedef indexstore_symbol_t (*fn_occurrence_get_symbol)(indexstore_occurrence_t);
typedef uint64_t (*fn_occurrence_get_roles)(indexstore_occurrence_t);
typedef void (*fn_occurrence_get_line_col)(indexstore_occurrence_t, unsigned *, unsigned *);
typedef indexstore_string_ref_t (*fn_symbol_get_string)(indexstore_symbol_t);
typedef int (*fn_symbol_get_kind)(indexstore_symbol_t);
typedef void *indexstore_symbol_relation_t;
typedef bool (*fn_occurrence_relations_apply_f)(indexstore_occurrence_t, void *, bool (*)(void *, indexstore_symbol_relation_t));
typedef uint64_t (*fn_symbol_relation_get_roles)(indexstore_symbol_relation_t);
typedef indexstore_symbol_t (*fn_symbol_relation_get_symbol)(indexstore_symbol_relation_t);
