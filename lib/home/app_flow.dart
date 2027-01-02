part of '../main.dart';

// Ayarlar, açılış, son ürünler ve sayfa geçişleri.
extension _AppFlow on _HomePageState {
  Future<void> loadSkinProfile() async {
    if (!widget.persistSettings) return;
    try {
      final result = await SkinTestStorage.load();
      if (mounted) {
        _update(() {
          skinResult = result;
          if (result != null) skin = result.type.label;
        });
      }
    } catch (_) {
      if (mounted) {
        _update(() => storageError = copy(
            'Cilt profili yüklenemedi. Tercihlerden yeniden test yapabilirsin.',
            'Skin profile could not load. Retake the test in preferences.'));
      }
    }
  }

  Future<void> loadSettings() async {
    try {
      final settings =
          widget.initialSettings ?? await (await settingsStore).load();
      final recent = widget.initialProducts ??
          (widget.initialSettings == null
              ? await (await localStore).recent(limit: null)
              : <LocalProduct>[]);
      if (!mounted) return;
      _update(() {
        onboarding = !settings.introSeen;
        english = settings.english;
        skin = skinResult?.type.label ?? settings.skin;
        preferences.addAll(settings.preferences);
        libraryProducts = recent;
        recentProducts = recent.take(5).toList();
      });
      await syncPendingSubmissions();
    } catch (_) {
      if (mounted) {
        _update(() => storageError = copy(
            'Yerel kayıtlar yüklenemedi. Tarama yapabilirsin; kayıtlar için uygulamayı yeniden açmayı dene.',
            'Local records could not load. You can still scan; try reopening to access saved records.'));
      }
    } finally {
      if (mounted) _update(() => loadingSettings = false);
    }
  }

  Future<void> persistSettings() async {
    if (!widget.persistSettings) return;
    try {
      await (await settingsStore).save(AppSettings(
          introSeen: !onboarding,
          english: english,
          skin: skin,
          preferences: preferences.toList()));
    } catch (_) {
      if (mounted) {
        _update(() => storageError = copy(
            'Tercihler kaydedilemedi. Bu oturumda kullanabilirsin.',
            'Preferences could not be saved. They remain available in this session.'));
      }
    }
  }

  void finishOnboarding({bool profile = false}) {
    _update(() {
      onboarding = false;
      page = profile ? 1 : 0;
    });
    persistSettings();
  }

  Future<void> refreshRecent() async {
    try {
      final recent = await (await localStore).recent(limit: null);
      if (mounted) {
        _update(() {
          libraryProducts = recent;
          recentProducts = recent.take(5).toList();
        });
      }
    } catch (_) {
      if (mounted) {
        _update(() => storageError = copy(
            'Kaydedilen ürünler listesi yenilenemedi.',
            'Saved products could not be refreshed.'));
      }
    }
  }

  Future<void> syncPendingSubmissions() {
    if (!ProductRepository.catalogConfigured ||
        syncingSubmissions ||
        wipingData) {
      return Future.value();
    }
    syncingSubmissions = true;
    return submissionSync = _sendPendingSubmissions();
  }

  Future<void> _sendPendingSubmissions() async {
    try {
      final store = await localStore;
      final pending = await store.pendingSubmissions();
      var failed = 0;
      for (final item in pending) {
        // Deleting all data must not be followed by another send.
        if (wipingData) return;
        if (!CommunitySubmission.accepts(item.product.barcode)) {
          // Can never be accepted; retrying would keep it queued forever.
          await store.removePendingSubmission(item);
          continue;
        }
        try {
          await CommunitySubmission.submit(item.product,
              language: item.language);
          await store.removePendingSubmission(item);
        } catch (_) {
          failed++;
        }
      }
      if (failed > 0 && mounted) {
        _update(() => storageError = copy(
            '$failed ürün internet bağlantısı bekliyor; bağlantı gelince tekrar eşitlenecek.',
            '$failed product contribution(s) are waiting for internet and will retry automatically.'));
      }
    } on FormatException {
      if (mounted) {
        _update(() => storageError = copy(
            'Bekleyen ortak kaynak kayıtları okunamadı.',
            'Pending shared-source records could not be read.'));
      }
    } finally {
      syncingSubmissions = false;
    }
  }

  Future<void> confirmDeleteAllData() async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
              title: Text(copy('Tüm veriler silinsin mi?', 'Delete all data?')),
              content: SingleChildScrollView(
                  child: Text(copy(
                      'Bu telefondaki ürünler, fotoğraflar, bekleyen gönderimler, tercihler, alerji seçimleri, cilt sonucu ve saklanan oturum silinecek. Geri alınamaz. Ortak kataloğa daha önce gönderilenler sunucuda kalır.',
                      'Products, photos, pending contributions, preferences, allergy choices, the skin result and the stored session on this phone will be deleted. This cannot be undone. Anything already sent to the shared catalogue stays on the server.'))),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(copy('Vazgeç', 'Cancel'))),
                FilledButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(copy('Hepsini sil', 'Delete everything'))),
              ],
            ));
    if (confirmed != true || !mounted) return;
    await deleteAllData();
  }

  Future<void> deleteAllData() async {
    final messenger = ScaffoldMessenger.of(context);
    final done = copy('Cihazdaki verilerin silindi.',
        'Your data on this device was deleted.');
    final failed = copy('Verilerin bir kısmı silinemedi. Tekrar dene.',
        'Some data could not be deleted. Please retry.');
    wipingData = true;
    // A removal still waiting for its undo period must not run afterwards.
    messenger.clearSnackBars();
    _update(() => reading = true);
    var deleted = false;
    try {
      // A send already under way would write the queue and session again.
      // Its own failure must not stop the deletion.
      await submissionSync?.catchError((Object _) {});
      await wipeLocalData(
          products: await localStore,
          settings: await settingsStore,
          session: widget.communitySession ?? CommunitySubmission.session,
          temporaryDirectories:
              widget.temporaryDirectories ?? await deviceTemporaryDirectories());
      deleted = true;
    } catch (_) {
      // Reported below; what could be deleted is already gone.
    }
    ProductRepository.clearLookupCache();
    PaintingBinding.instance.imageCache.clear();
    wipingData = false;
    if (!mounted) return;
    if (!deleted) {
      _update(() => reading = false);
      await refreshRecent();
      messenger.showSnackBar(SnackBar(content: Text(failed)));
      return;
    }
    _update(() {
      reading = false;
      resetProduct();
      page = 0;
      category = 'food';
      onboarding = true;
      english = false;
      skin = 'Henüz seçilmedi';
      skinResult = null;
      preferences.clear();
      recentProducts = [];
      libraryProducts = [];
      libraryQuery = '';
      libraryTab = 0;
      catalogueQuery = '';
      contributionQuery = '';
      criteriaQuery = '';
      hideConflicting = false;
      catalogueConflictCache.clear();
      storageError = null;
    });
    messenger.showSnackBar(SnackBar(content: Text(done)));
  }

  Future<List<Directory>> deviceTemporaryDirectories() async => [
        await getTemporaryDirectory(),
        // iOS pickers write to NSTemporaryDirectory, not the caches folder.
        if (Platform.isIOS) Directory.systemTemp,
      ];

  String dateLabel(DateTime value) {
    final date = value.toLocal();
    return '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';
  }

  void resetProduct() {
    contributing = false;
    barcodeSearching = false;
    lookupStep = 0;
    label.clear();
    activeBarcode = null;
    activeLocalId = null;
    activeLocalProduct = null;
    localReviewDate = null;
    productName = null;
    productRecord = null;
    photoPath = null;
    photoPaths.clear();
    rawOcrText = '';
    reviewedNutrition = null;
    nutritionDraft = {};
    editingNutrition = false;
    scanError = null;
    matches = null;
    complete = false;
    editingReview = false;
    ingredientSectionDetected = false;
    stage = ScanStage.start;
  }

  void goHome() {
    FocusScope.of(context).unfocus();
    _update(() {
      resetProduct();
      page = 0;
    });
  }

  void backStep() {
    FocusScope.of(context).unfocus();
    _update(() =>
        stage = stage == ScanStage.result ? ScanStage.review : ScanStage.start);
  }
}
