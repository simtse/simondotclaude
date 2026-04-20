# Gradle Patterns

Conventions for `build.gradle.kts` files and Gradle configuration.

---

## Version Catalog

### Always use `libs.` references from the version catalog

Never hardcode dependency coordinates or versions in build files. Use the version
catalog (`gradle/libs.versions.toml`) for all dependency references.

```kotlin
// Do this
dependencies {
  implementation(libs.kotlinx.coroutines.core)
  implementation(libs.dagger)
  testImplementation(libs.truth)
  testImplementation(libs.turbine)
}
```

```kotlin
// Not this — hardcoded coordinates
dependencies {
  implementation("org.jetbrains.kotlinx:kotlinx-coroutines-core:1.7.3")
  implementation("com.google.dagger:dagger:2.48")
}
```

---

## Plugin Aliases

### Use catalog plugin aliases

Reference plugins through the version catalog using `alias()`.

```kotlin
// Do this
plugins {
  alias(libs.plugins.kotlin.jvm)
  alias(libs.plugins.kotlin.kapt)
}
```

```kotlin
// Not this — hardcoded plugin IDs and versions
plugins {
  id("org.jetbrains.kotlin.jvm") version "1.9.0"
}
```

---

## Dependency Declarations

### `api` vs `implementation`

Use `implementation` by default. Use `api` only when the dependency's types are
exposed in your module's public API.

### Always sort dependencies alphabetically

Within each configuration block (`api`, `implementation`, `testImplementation`, etc.),
sort dependencies alphabetically by their full reference.

```kotlin
dependencies {
  api(libs.dagger)

  implementation(libs.kotlinx.coroutines.core)
  implementation(libs.moshi)
  implementation(libs.okhttp)

  testImplementation(libs.kotlinx.coroutines.test)
  testImplementation(libs.truth)
  testImplementation(libs.turbine)

  testImplementation(testFixtures(projects.services.salesforce))
}
```

### Test dependencies

Use `testImplementation` for unit test dependencies. Use `testFixturesImplementation`
when fakes are shared across modules via test fixtures.

---