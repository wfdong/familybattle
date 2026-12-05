#include "gdextension_interface.h"
#include <stdint.h>
#include <stdbool.h>

#include <stdlib.h>

extern void family_store_command(int64_t command, int64_t value);
extern char *family_store_drain(void);

static GDExtensionClassLibraryPtr library;
static GDExtensionInterfaceClassdbRegisterExtensionClass6 register_class;
static GDExtensionInterfaceClassdbRegisterExtensionClassMethod register_method;
static GDExtensionInterfaceClassdbUnregisterExtensionClass unregister_class;
static GDExtensionInterfaceStringNameNewWithLatin1Chars make_name;
static GDExtensionInterfaceStringNewWithUtf8Chars make_string;
static GDExtensionInterfaceVariantDestroy destroy_variant;
static GDExtensionInterfaceVariantGetType variant_type;
static GDExtensionTypeFromVariantConstructorFunc to_int;
static GDExtensionVariantFromTypeConstructorFunc from_string;
static GDExtensionPtrDestructor destroy_name;
static GDExtensionPtrDestructor destroy_string;

// String and StringName are pointer-sized in Godot's 64-bit Apple ABI.
typedef void *GodotString;
static GodotString class_name;

static void command_call(void *data, GDExtensionClassInstancePtr instance,
        const GDExtensionConstVariantPtr *arguments, GDExtensionInt count,
        GDExtensionVariantPtr result, GDExtensionCallError *error) {
    if (count != 2) {
        error->error = count < 2 ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
        error->expected = 2;
        return;
    }
    int64_t values[2];
    for (int i = 0; i < 2; ++i) {
        if (variant_type(arguments[i]) != GDEXTENSION_VARIANT_TYPE_INT) {
            error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
            error->argument = i;
            error->expected = GDEXTENSION_VARIANT_TYPE_INT;
            return;
        }
        to_int(&values[i], (GDExtensionVariantPtr)arguments[i]);
    }
    family_store_command(values[0], values[1]);
    error->error = GDEXTENSION_CALL_OK;
}

static void command_ptrcall(void *data, GDExtensionClassInstancePtr instance,
        const GDExtensionConstTypePtr *arguments, GDExtensionTypePtr result) {
    family_store_command(*(const int64_t *)arguments[0], *(const int64_t *)arguments[1]);
}

static void drain_ptrcall(void *data, GDExtensionClassInstancePtr instance,
        const GDExtensionConstTypePtr *arguments, GDExtensionTypePtr result) {
    char *events = family_store_drain();
    make_string(result, events ? events : "");
    free(events);
}

static void drain_call(void *data, GDExtensionClassInstancePtr instance,
        const GDExtensionConstVariantPtr *arguments, GDExtensionInt count,
        GDExtensionVariantPtr result, GDExtensionCallError *error) {
    if (count != 0) {
        error->error = GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
        error->expected = 0;
        return;
    }
    GodotString output;
    drain_ptrcall(data, instance, NULL, &output);
    destroy_variant(result);
    from_string(result, &output);
    destroy_string(&output);
    error->error = GDEXTENSION_CALL_OK;
}

static void free_instance(void *data, GDExtensionClassInstancePtr instance) {}

static void initialize(void *data, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;

    GodotString parent, command, drain, first, second, empty_name, empty_string;
    make_name(&class_name, "FamilyBattleStoreKit", false);
    make_name(&parent, "Object", false);
    make_name(&command, "dispatch", false);
    make_name(&drain, "drain", false);
    make_name(&first, "command", false);
    make_name(&second, "value", false);
    make_name(&empty_name, "", false);
    make_string(&empty_string, "");

    const GDExtensionClassCreationInfo6 type = {
        .is_abstract = true, .is_exposed = true, .free_instance_func = free_instance
    };
    register_class(library, &class_name, &parent, &type);

    GDExtensionPropertyInfo integers[] = {
        {GDEXTENSION_VARIANT_TYPE_INT, &first, &empty_name, 0, &empty_string, 6},
        {GDEXTENSION_VARIANT_TYPE_INT, &second, &empty_name, 0, &empty_string, 6}
    };
    GDExtensionClassMethodArgumentMetadata metadata[] = {
        GDEXTENSION_METHOD_ARGUMENT_METADATA_INT_IS_INT64, GDEXTENSION_METHOD_ARGUMENT_METADATA_INT_IS_INT64
    };
    const GDExtensionClassMethodInfo command_method = {
        .name = &command, .call_func = command_call, .ptrcall_func = command_ptrcall,
        .method_flags = GDEXTENSION_METHOD_FLAG_STATIC, .argument_count = 2,
        .arguments_info = integers, .arguments_metadata = metadata
    };
    GDExtensionPropertyInfo string = {
        GDEXTENSION_VARIANT_TYPE_STRING, &empty_name, &empty_name, 0, &empty_string, 6
    };
    const GDExtensionClassMethodInfo drain_method = {
        .name = &drain, .call_func = drain_call, .ptrcall_func = drain_ptrcall,
        .method_flags = GDEXTENSION_METHOD_FLAG_STATIC, .has_return_value = true, .return_value_info = &string
    };
    register_method(library, &class_name, &command_method);
    register_method(library, &class_name, &drain_method);

    destroy_name(&parent);
    destroy_name(&command);
    destroy_name(&drain);
    destroy_name(&first);
    destroy_name(&second);
    destroy_name(&empty_name);
    destroy_string(&empty_string);
}

static void deinitialize(void *data, GDExtensionInitializationLevel level) {
    if (level != GDEXTENSION_INITIALIZATION_SCENE) return;
    unregister_class(library, &class_name);
    destroy_name(&class_name);
}

__attribute__((visibility("default")))
GDExtensionBool family_battle_storekit_init(GDExtensionInterfaceGetProcAddress get,
        GDExtensionClassLibraryPtr handle, GDExtensionInitialization *initialization) {
    library = handle;
    register_class = (GDExtensionInterfaceClassdbRegisterExtensionClass6)get("classdb_register_extension_class6");
    register_method = (GDExtensionInterfaceClassdbRegisterExtensionClassMethod)get("classdb_register_extension_class_method");
    unregister_class = (GDExtensionInterfaceClassdbUnregisterExtensionClass)get("classdb_unregister_extension_class");
    make_name = (GDExtensionInterfaceStringNameNewWithLatin1Chars)get("string_name_new_with_latin1_chars");
    make_string = (GDExtensionInterfaceStringNewWithUtf8Chars)get("string_new_with_utf8_chars");
    destroy_variant = (GDExtensionInterfaceVariantDestroy)get("variant_destroy");
    variant_type = (GDExtensionInterfaceVariantGetType)get("variant_get_type");
    to_int = ((GDExtensionInterfaceGetVariantToTypeConstructor)get("get_variant_to_type_constructor"))(GDEXTENSION_VARIANT_TYPE_INT);
    from_string = ((GDExtensionInterfaceGetVariantFromTypeConstructor)get("get_variant_from_type_constructor"))(GDEXTENSION_VARIANT_TYPE_STRING);
    GDExtensionInterfaceVariantGetPtrDestructor get_destructor =
        (GDExtensionInterfaceVariantGetPtrDestructor)get("variant_get_ptr_destructor");
    destroy_name = get_destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
    destroy_string = get_destructor(GDEXTENSION_VARIANT_TYPE_STRING);
    initialization->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
    initialization->initialize = initialize;
    initialization->deinitialize = deinitialize;
    return true;
}
