# Rules applied to apps that use the reader and shrink their code with R8.

# The API responses are parsed with Gson, which reads these classes by field name.
-keep class com.magicblox.magicbloxreader.data.models.** { *; }
