import '../../../core/result.dart';

typedef LocalFolder = ({String uri, String name});

/// [id] identifies the file inside its [LocalFolder]; null stands for the folder itself.
typedef LocalEntry = ({String id, String name, bool isDirectory, int size, DateTime? modified});

/// A file chosen in the system picker, outside the folder; [id] is how [LocalFiles.copyPicked] finds it.
typedef PickedFile = ({String id, String name, int size});

/// The phone side of the file browser: one folder the user picked, and what is inside it.
abstract interface class LocalFiles {
  Future<LocalFolder?> pickFolder();

  Future<LocalFolder?> savedFolder();

  /// Files from anywhere on the device, through the system picker; empty if the user backs out.
  Future<List<PickedFile>> pickFiles();

  Future<Result<void>> copyPicked(String id, String path);

  Future<void> saveFolder(LocalFolder folder);

  Future<Result<List<LocalEntry>>> list(LocalFolder folder, String? directoryId);

  /// Copies the file [id] to [path], a scratch file of the app.
  Future<Result<void>> copyIn(LocalFolder folder, String id, String path);

  /// Copies the scratch file [path] into [directoryId] as [name], replacing a file with that name.
  Future<Result<void>> copyOut(LocalFolder folder, String? directoryId, String name, String path);

  Future<Result<void>> delete(LocalFolder folder, String id);

  /// A path for a scratch copy of [name]; hand it to [discardScratch] when done.
  Future<String> scratchPath(String name);

  Future<void> discardScratch(String path);
}
