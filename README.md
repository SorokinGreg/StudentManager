# StudentManager QA

StudentManager is a full-stack student record management application. The Android client displays and edits students, communicates with a Kotlin Spring Boot API, and stores local data using Room. The backend persists student records in PostgreSQL.

## Repository layout

```text
StudentManager-QA/
├── StudentManager_app/       # Android Gradle project
│   ├── app/src/              # Kotlin, manifest, Android resources, tests
│   ├── gradle/               # Wrapper and version catalog
│   └── LICENSE
├── crudSpringBoot/           # Spring Boot Gradle project
│   ├── src/main/             # Controllers, entity, repository, templates
│   ├── src/test/             # Backend context test
│   ├── gradle/               # Wrapper
│   └── LICENSE
├── START.cmd                # Windows backend launcher
├── .gitignore
└── README.md
```

Both components have their own Gradle settings and wrapper. Build them independently from their respective directories.

## Architecture and dependencies

```text
Android activities / ViewModels
             |
       MainRepository
       /            \
   Room DAO       Retrofit + RxJava2
                        | HTTP
                 StudentController
                        |
                 StudentRepository
                        | JPA / Hibernate
                   PostgreSQL
```

| Component | Dependencies and tooling |
| --- | --- |
| Android | Kotlin 2.0.21, Android Gradle Plugin 8.9.1, Gradle 8.13 |
| Android libraries | Retrofit 3.0.0, Gson converter, RxJava2, Room 2.8.2, Lifecycle, ViewBinding, SweetAlertDialog |
| Backend | Kotlin 1.9.25, Spring Boot 3.4.5, Gradle 8.13, Java 17 |
| Backend libraries | Spring Web, Spring Data JPA, Hibernate, PostgreSQL JDBC driver, Jackson, Thymeleaf |

## Prerequisites

- JDK 17 for Gradle and the backend Java toolchain. Configure `JAVA_HOME` to point to your JDK installation and ensure `java` is available. The Android source and Kotlin bytecode targets are Java 11.
- Android Studio with Android SDK Platform 36 and platform-tools. The app has minimum SDK 24 and target SDK 36. Use JDK 17 as the Gradle JDK.
- PostgreSQL running locally on port 5432, with a dedicated database and role as described below.
- Internet access on the first Gradle build to download the wrapper distribution and dependencies. A separate Gradle installation is unnecessary.

Check Java from your terminal.

```sh
java -version
```

On Windows, if you need to set Java for the current PowerShell session, substitute your installed JDK path.

```powershell
$env:JAVA_HOME = '<path-to-jdk-17>'
$env:Path = "$env:JAVA_HOME\bin;$env:Path"
java -version
```

## PostgreSQL setup

The backend uses the following defaults in `crudSpringBoot/src/main/resources/application.properties`.

| Property | Value |
| --- | --- |
| Host and port | `localhost:5432` |
| Database | `student_manager` |
| Role | `student_app` |
| Password | `${DB_PASSWORD}` (environment variable) |
| Hibernate schema management | `update` |
| HTTP address and port | `127.0.0.1:8080` |

Create a dedicated database using an administrator account. If the role and database already exist for this project, use the existing dedicated setup.

```sh
psql -U postgres -d postgres
```

```sql
CREATE ROLE student_app LOGIN;
\password student_app
CREATE DATABASE student_manager OWNER student_app;
\q
```

The `\password` command prompts for the new role's password interactively. Use that password as `DB_PASSWORD` for the backend process. Hibernate may update the schema when the application starts, so use a dedicated development database. The application does not include database credentials or a database dump in this repository.

## Run the backend

On Windows, from the repository root, run:

```powershell
.\START.cmd
```

The launcher uses `JAVA_HOME` or Java on `PATH`. It passes an existing `DB_PASSWORD` to Gradle, or prompts for the password without echoing it. It starts Spring Boot independently of Android Studio, an emulator, and ADB.

To request ADB reverse for a running Android emulator as part of startup:

```powershell
.\START.cmd --adb-reverse
```

If ADB reverse cannot be configured, backend startup continues.

You can also start the backend directly from PowerShell.

```powershell
cd crudSpringBoot
$env:DB_PASSWORD = [System.Net.NetworkCredential]::new('', (Read-Host 'PostgreSQL password' -AsSecureString)).Password
.\gradlew.bat --no-daemon bootRun
Remove-Item Env:DB_PASSWORD
```

On Linux or macOS with Bash:

```bash
cd crudSpringBoot
read -rsp 'PostgreSQL password: ' DB_PASSWORD
echo
export DB_PASSWORD
./gradlew --no-daemon bootRun
unset DB_PASSWORD
```

The API is available at `http://127.0.0.1:8080/` after successful startup.

To build the backend without connecting to a database, run `gradlew.bat assemble` on Windows or `./gradlew assemble` on Linux/macOS from `crudSpringBoot/`. This assembles the WAR. Use `testClasses` to compile the tests separately. The `build` task also runs the existing Spring Boot context test, which requires a configured database.

## Run the Android app

1. Start the backend and keep it running.
2. Open `StudentManager_app/` in Android Studio and sync Gradle with JDK 17 and Android SDK Platform 36. Android Studio creates the local SDK configuration automatically. You may also set `ANDROID_HOME` to your SDK directory.
3. Start an emulator running Android API 24 or newer, or connect a device with USB debugging enabled.
4. Configure ADB reverse. The current Retrofit `BASE_URL` in `utils/Constance.kt` is `http://127.0.0.1:8080/`, which refers to the Android device itself. ADB reverse forwards the device's port 8080 to the host.

   ```sh
   adb devices
   adb -e reverse tcp:8080 tcp:8080
   ```

   For a connected physical device or when several devices are present, use `adb -s <device-serial> reverse tcp:8080 tcp:8080` with the serial from `adb devices`.

5. Run the `app` configuration from Android Studio.

To build a debug APK from a terminal, change to `StudentManager_app/` and use:

```powershell
.\gradlew.bat assembleDebug
```

On Linux or macOS use `./gradlew assembleDebug`. The APK is generated under `app/build/outputs/apk/debug/` and is ignored by Git.

## REST API

The routes below match `StudentController.kt` and the Android Retrofit interface in `ApiService.kt`.

| Method | Path | Request | Current behavior |
| --- | --- | --- | --- |
| GET | `/students` | None | Returns a JSON array of students with HTTP 200 |
| POST | `/students` | Student JSON | Saves the student and returns an empty response body on success |
| PUT | `/students/updating/{id}` | Student JSON | Updates name, course and score for the URL ID if found, with an empty response body |
| DELETE | `/students/deleting{id}` | None | Deletes by ID, with an empty response body on success |

Student JSON uses a nullable numeric `id` (Long), string `name` and `course`, and integer `score`. For a new student use `"id": null` so JPA can generate the ID.

```json
{
  "id": null,
  "name": "QA Example",
  "course": "Android",
  "score": 18
}
```

The deletion path has no slash between `deleting` and the ID, for example `/students/deleting42`. The write handlers currently return Kotlin `Unit`. Their constructed `ResponseEntity` values are discarded, so clients should not expect the success strings or the intended 404 from PUT when an ID is absent.

`UserController.kt` also serves the Thymeleaf pages `GET /index` and `GET /login`. The login page simulates login in the browser. The current student API has no authentication and uses local HTTP for development.

### Verify the API

With the backend running against the dedicated development database, the following PowerShell sequence creates and then removes a synthetic student. It retrieves the generated ID from GET because POST returns no ID.

```powershell
$base = 'http://127.0.0.1:8080'
Invoke-RestMethod "$base/students"

$name = 'QA Example ' + [guid]::NewGuid().ToString('N')
$student = @{ id = $null; name = $name; course = 'Android'; score = 18 }
Invoke-RestMethod "$base/students" -Method Post -ContentType 'application/json' -Body ($student | ConvertTo-Json)

$created = (Invoke-RestMethod "$base/students") | Where-Object { $_.name -eq $name }
if (-not $created) { throw 'Created student not found' }
$id = $created.id

$student.id = $id
$student.score = 20
Invoke-RestMethod "$base/students/updating/$id" -Method Put -ContentType 'application/json' -Body ($student | ConvertTo-Json)
(Invoke-RestMethod "$base/students") | Where-Object { $_.id -eq $id }

Invoke-RestMethod "$base/students/deleting$id" -Method Delete
(Invoke-RestMethod "$base/students") | Where-Object { $_.id -eq $id }
```

Check that the updated record has score `20` and that the final query returns no record with that ID. A read-only check can also be performed using `curl http://127.0.0.1:8080/students`.

## Original projects and licenses

- [StudentManager Android](https://github.com/omidiDeveloper/StudentManager) — [original MIT license](StudentManager_app/LICENSE).
- [crudSpringBoot backend](https://github.com/omidiDeveloper/crudSpringBoot) — [original MIT license](crudSpringBoot/LICENSE).

The component licenses retain their original copyright notices.
## Quick Start with Docker

### Prerequisites

- Git
- Docker Desktop
- Android Studio (for mobile testing)

### Start the environment

```bash
cp .env.example .env
```

Set your database password in `.env`.

```bash
docker compose up -d --build
```

PostgreSQL and Spring Boot will start automatically.
A fresh, empty database is populated with 100 test students.

### Service endpoints

| Service | Address |
|---|---|
| REST API | http://localhost:8080/students |
| PostgreSQL | localhost:5433 |

Database: `student_manager`

Username: `student_app`

### Android application

Open `StudentManager_app` in Android Studio.
Start the emulator and run:

```bash
adb reverse tcp:8080 tcp:8080
```

Run the Android application.

### Stop the environment

```bash
docker compose down
```

Database records are preserved in a Docker volume.

Warning: `docker compose down -v` deletes the database volume.