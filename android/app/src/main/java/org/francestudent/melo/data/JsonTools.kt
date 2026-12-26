package org.francestudent.melo.data

import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.contentOrNull
import java.io.IOException

/** The response does not have the expected shape. */
class DecodingException(message: String) : IOException(message)

/** Parses a JSON object. The library reads a bare word such as `<html>` as a value: it is refused here. */
internal fun parseJson(text: String): JsonObject = try {
    Json.parseToJsonElement(text) as? JsonObject
} catch (_: SerializationException) {
    null
} ?: throw DecodingException("Invalid JSON")

/** Child by key, or null when this is not an object: lets lookups be chained safely. */
internal operator fun JsonElement?.get(key: String): JsonElement? = (this as? JsonObject)?.get(key)

internal val JsonElement?.items: List<JsonElement> get() = (this as? JsonArray).orEmpty()

internal val JsonElement?.string: String? get() = (this as? JsonPrimitive)?.contentOrNull

/** Every value stored under [key], at any depth, in document order. */
internal fun JsonElement?.findAll(key: String): Sequence<JsonElement> = sequence {
    when (val node = this@findAll) {
        is JsonObject -> for ((name, value) in node) {
            if (name == key) yield(value) else yieldAll(value.findAll(key))
        }
        is JsonArray -> for (value in node) yieldAll(value.findAll(key))
        else -> Unit
    }
}
