-module(erl_vix_nif).

-export([
    %% GObject
    nif_g_object_type_name/1,
    nif_g_object_unref/1,

    %% GType
    nif_g_type_from_instance/1,
    nif_g_type_name/1,

    %% VipsInterpolate
    nif_interpolate_new/1,

    %% VipsImage
    nif_image_new_from_file/1,
    nif_image_new_from_image/2,
    nif_image_copy_memory/1,
    nif_image_write_to_file/2,
    nif_image_write_to_buffer/2,
    nif_image_new/0,
    nif_image_new_temp_file/1,
    nif_image_new_matrix_from_array/5,
    nif_image_get_fields/1,
    nif_image_get_header/2,
    nif_image_get_as_string/2,
    nif_image_hasalpha/1,
    nif_image_new_from_source/2,
    nif_image_to_target/3,
    nif_image_new_from_binary/5,
    nif_image_write_to_binary/1,
    nif_image_write_area_to_binary/2,

    %% VipsImage metadata (unsafe)
    nif_image_update_metadata/3,
    nif_image_set_metadata/4,
    nif_image_remove_metadata/2,

    %% VipsOperation
    nif_vips_operation_call/2,
    nif_vips_operation_get_arguments/1,
    nif_vips_operation_list/0,
    nif_vips_enum_list/0,
    nif_vips_flag_list/0,

    %% Vips config
    nif_vips_cache_set_max/1,
    nif_vips_cache_get_max/0,
    nif_vips_concurrency_set/1,
    nif_vips_concurrency_get/0,
    nif_vips_cache_set_max_files/1,
    nif_vips_cache_get_max_files/0,
    nif_vips_cache_set_max_mem/1,
    nif_vips_cache_get_max_mem/0,
    nif_vips_leak_set/1,
    nif_vips_tracked_get_mem/0,
    nif_vips_tracked_get_mem_highwater/0,
    nif_vips_version/0,
    nif_vips_shutdown/0,
    nif_vips_nickname_find/1,

    %% VipsBoxed
    nif_int_array/1,
    nif_image_array/1,
    nif_double_array/1,
    nif_vips_blob/1,
    nif_vips_ref_string/1,
    nif_vips_int_array_to_erl_list/1,
    nif_vips_double_array_to_erl_list/1,
    nif_vips_image_array_to_erl_list/1,
    nif_vips_blob_to_erl_binary/1,
    nif_vips_ref_string_to_erl_binary/1,
    nif_g_boxed_unref/1,

    %% VipsForeign
    nif_foreign_find_load/1,
    nif_foreign_find_save/1,
    nif_foreign_find_load_buffer/1,
    nif_foreign_find_save_buffer/1,
    nif_foreign_find_load_source/1,
    nif_foreign_find_save_target/1,
    nif_foreign_get_suffixes/0,
    nif_foreign_get_loader_suffixes/0,

    %% Pipe/Syscalls
    nif_pipe_open/1,
    nif_write/2,
    nif_read/2,
    nif_source_new/0,
    nif_target_new/0
]).

-on_load(init/0).

init() ->
    PrivDir = code:priv_dir(erl_vix),
    LoadInfo = #{nif_logger_level => none},
    erlang:load_nif(filename:join(PrivDir, "erl_vix_nif"), LoadInfo).

%% GObject
nif_g_object_type_name(_Obj) -> erlang:nif_error(not_loaded).
nif_g_object_unref(_Obj) -> erlang:nif_error(not_loaded).

%% GType
nif_g_type_from_instance(_Instance) -> erlang:nif_error(not_loaded).
nif_g_type_name(_Type) -> erlang:nif_error(not_loaded).

%% VipsInterpolate
nif_interpolate_new(_Name) -> erlang:nif_error(not_loaded).

%% VipsImage
nif_image_new_from_file(_Src) -> erlang:nif_error(not_loaded).
nif_image_new_from_image(_VipsImage, _ValueList) -> erlang:nif_error(not_loaded).
nif_image_copy_memory(_VipsImage) -> erlang:nif_error(not_loaded).
nif_image_write_to_file(_VipsImage, _Dst) -> erlang:nif_error(not_loaded).
nif_image_write_to_buffer(_VipsImage, _Suffix) -> erlang:nif_error(not_loaded).
nif_image_new() -> erlang:nif_error(not_loaded).
nif_image_new_temp_file(_Format) -> erlang:nif_error(not_loaded).
nif_image_new_matrix_from_array(_Height, _Width, _List, _Scale, _Offset) -> erlang:nif_error(not_loaded).
nif_image_get_fields(_VipsImage) -> erlang:nif_error(not_loaded).
nif_image_get_header(_VipsImage, _Name) -> erlang:nif_error(not_loaded).
nif_image_get_as_string(_VipsImage, _Name) -> erlang:nif_error(not_loaded).
nif_image_hasalpha(_VipsImage) -> erlang:nif_error(not_loaded).
nif_image_new_from_source(_VipsSource, _Opts) -> erlang:nif_error(not_loaded).
nif_image_to_target(_VipsImage, _VipsTarget, _Suffix) -> erlang:nif_error(not_loaded).
nif_image_new_from_binary(_Binary, _Width, _Height, _Bands, _BandFormat) -> erlang:nif_error(not_loaded).
nif_image_write_to_binary(_VipsImage) -> erlang:nif_error(not_loaded).
nif_image_write_area_to_binary(_VipsImage, _ParamsList) -> erlang:nif_error(not_loaded).

%% VipsImage metadata (unsafe)
nif_image_update_metadata(_VipsImage, _Name, _Value) -> erlang:nif_error(not_loaded).
nif_image_set_metadata(_VipsImage, _Name, _TypeName, _Value) -> erlang:nif_error(not_loaded).
nif_image_remove_metadata(_VipsImage, _Name) -> erlang:nif_error(not_loaded).

%% VipsOperation
nif_vips_operation_call(_Name, _InputArgs) -> erlang:nif_error(not_loaded).
nif_vips_operation_get_arguments(_OpName) -> erlang:nif_error(not_loaded).
nif_vips_operation_list() -> erlang:nif_error(not_loaded).
nif_vips_enum_list() -> erlang:nif_error(not_loaded).
nif_vips_flag_list() -> erlang:nif_error(not_loaded).

%% Vips config
nif_vips_cache_set_max(_Max) -> erlang:nif_error(not_loaded).
nif_vips_cache_get_max() -> erlang:nif_error(not_loaded).
nif_vips_concurrency_set(_Concurrency) -> erlang:nif_error(not_loaded).
nif_vips_concurrency_get() -> erlang:nif_error(not_loaded).
nif_vips_cache_set_max_files(_MaxFiles) -> erlang:nif_error(not_loaded).
nif_vips_cache_get_max_files() -> erlang:nif_error(not_loaded).
nif_vips_cache_set_max_mem(_MaxMem) -> erlang:nif_error(not_loaded).
nif_vips_cache_get_max_mem() -> erlang:nif_error(not_loaded).
nif_vips_leak_set(_Integer) -> erlang:nif_error(not_loaded).
nif_vips_tracked_get_mem() -> erlang:nif_error(not_loaded).
nif_vips_tracked_get_mem_highwater() -> erlang:nif_error(not_loaded).
nif_vips_version() -> erlang:nif_error(not_loaded).
nif_vips_shutdown() -> erlang:nif_error(not_loaded).
nif_vips_nickname_find(_TypeName) -> erlang:nif_error(not_loaded).

%% VipsBoxed
nif_int_array(_List) -> erlang:nif_error(not_loaded).
nif_image_array(_List) -> erlang:nif_error(not_loaded).
nif_double_array(_List) -> erlang:nif_error(not_loaded).
nif_vips_blob(_Binary) -> erlang:nif_error(not_loaded).
nif_vips_ref_string(_Binary) -> erlang:nif_error(not_loaded).
nif_vips_int_array_to_erl_list(_Array) -> erlang:nif_error(not_loaded).
nif_vips_double_array_to_erl_list(_Array) -> erlang:nif_error(not_loaded).
nif_vips_image_array_to_erl_list(_Array) -> erlang:nif_error(not_loaded).
nif_vips_blob_to_erl_binary(_Blob) -> erlang:nif_error(not_loaded).
nif_vips_ref_string_to_erl_binary(_RefString) -> erlang:nif_error(not_loaded).
nif_g_boxed_unref(_Obj) -> erlang:nif_error(not_loaded).

%% VipsForeign
nif_foreign_find_load(_Filename) -> erlang:nif_error(not_loaded).
nif_foreign_find_save(_Filename) -> erlang:nif_error(not_loaded).
nif_foreign_find_load_buffer(_Binary) -> erlang:nif_error(not_loaded).
nif_foreign_find_save_buffer(_Suffix) -> erlang:nif_error(not_loaded).
nif_foreign_find_load_source(_Source) -> erlang:nif_error(not_loaded).
nif_foreign_find_save_target(_Suffix) -> erlang:nif_error(not_loaded).
nif_foreign_get_suffixes() -> erlang:nif_error(not_loaded).
nif_foreign_get_loader_suffixes() -> erlang:nif_error(not_loaded).

%% Pipe/Syscalls
nif_pipe_open(_Mode) -> erlang:nif_error(not_loaded).
nif_write(_Fd, _Binary) -> erlang:nif_error(not_loaded).
nif_read(_Fd, _MaxSize) -> erlang:nif_error(not_loaded).
nif_source_new() -> erlang:nif_error(not_loaded).
nif_target_new() -> erlang:nif_error(not_loaded).
