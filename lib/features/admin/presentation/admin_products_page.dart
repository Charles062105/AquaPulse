import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../app/admin_navigation_bar.dart';
import '../../../app/app_dialogs.dart';
import '../../../features/products/providers/product_provider.dart';
import '../../../models/product.dart';
import '../../../services/product_image_uploader.dart';

enum _AvailabilityFilter { all, enabled, disabled, archived }

class AdminProductsPage extends StatefulWidget {
  final ProductImageUploader? imageUploader;

  const AdminProductsPage({super.key, this.imageUploader});

  @override
  State<AdminProductsPage> createState() => _AdminProductsPageState();
}

class _AdminProductsPageState extends State<AdminProductsPage> {
  String _query = '';
  _AvailabilityFilter _availabilityFilter = _AvailabilityFilter.all;
  late final ProductImageUploader _imageUploader;

  @override
  void initState() {
    super.initState();
    _imageUploader = widget.imageUploader ?? CloudinaryProductImageUploader();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductProvider>();
    final query = _query.trim().toLowerCase();
    final products = provider.allProducts
        .where((product) {
          final matchesQuery =
              query.isEmpty ||
              product.name.toLowerCase().contains(query) ||
              product.description.toLowerCase().contains(query) ||
              product.sizeLabel.toLowerCase().contains(query);
          final matchesAvailability = switch (_availabilityFilter) {
            _AvailabilityFilter.all => true,
            _AvailabilityFilter.enabled =>
              !product.archived && product.available,
            _AvailabilityFilter.disabled =>
              !product.archived && !product.available,
            _AvailabilityFilter.archived => product.archived,
          };
          return matchesQuery && matchesAvailability;
        })
        .toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product catalog'),
        actions: [
          IconButton(
            tooltip: 'Refresh products',
            onPressed: provider.loading ? null : provider.reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      bottomNavigationBar: const AdminNavigationBar(selectedIndex: 3),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: provider.saving || provider.loading
            ? null
            : () => _editProduct(context),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: Column(
        children: [
          if (provider.saving) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                labelText: 'Search products',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () => setState(() => _query = ''),
                        icon: const Icon(Icons.clear),
                      ),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: _AvailabilityFilter.values.map((filter) {
                final label = switch (filter) {
                  _AvailabilityFilter.all => 'All',
                  _AvailabilityFilter.enabled => 'Enabled',
                  _AvailabilityFilter.disabled => 'Disabled',
                  _AvailabilityFilter.archived => 'Archived',
                };
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _availabilityFilter == filter,
                    onSelected: (_) =>
                        setState(() => _availabilityFilter = filter),
                  ),
                );
              }).toList(),
            ),
          ),
          if (provider.loadError != null && provider.allProducts.isNotEmpty)
            _ProductErrorBanner(
              message: provider.loadError!,
              onRetry: provider.reload,
            ),
          Expanded(
            child: provider.loading && provider.allProducts.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : provider.loadError != null && provider.allProducts.isEmpty
                ? _ProductLoadError(
                    message: provider.loadError!,
                    onRetry: provider.reload,
                  )
                : products.isEmpty
                ? _EmptyProducts(
                    hasProducts: provider.allProducts.isNotEmpty,
                    onAdd: () => _editProduct(context),
                    onClear: () => setState(() {
                      _query = '';
                      _availabilityFilter = _AvailabilityFilter.all;
                    }),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
                    itemCount: products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return _ProductCard(
                        product: product,
                        enabled: !provider.saving,
                        onEdit: () => _editProduct(context, product),
                        onAvailabilityChanged: (available) =>
                            _setAvailability(context, product, available),
                        onArchive: () => _setArchived(context, product, true),
                        onRestore: () => _setArchived(context, product, false),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _editProduct(BuildContext context, [Product? product]) async {
    final provider = context.read<ProductProvider>();
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: product?.name ?? '');
    final description = TextEditingController(text: product?.description ?? '');
    final price = TextEditingController(
      text: product == null ? '' : product.price.toStringAsFixed(2),
    );
    final containerPrice = TextEditingController(
      text: product?.containerPrice?.toStringAsFixed(2) ?? '',
    );
    final size = TextEditingController(text: product?.size ?? '');
    var imageUrl = product?.imageUrl ?? '';
    var available = product?.available ?? true;
    final archived = product?.archived ?? false;
    var saving = false;
    var uploadingImage = false;
    String? saveError;
    String? uploadError;

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) {
            final colors = Theme.of(context).colorScheme;
            final textTheme = Theme.of(context).textTheme;
            final fieldSpacing = const SizedBox(height: 12);

            return AlertDialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              title: Text(
                product == null ? 'Add Product' : 'Edit Product',
                style: textTheme.titleLarge?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              content: SizedBox(
                width: 440,
                child: Form(
                  key: formKey,
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          key: const Key('product-image-control'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colors.secondaryContainer.withValues(
                              alpha: 0.45,
                            ),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colors.outlineVariant),
                          ),
                          child: Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  height: 116,
                                  width: double.infinity,
                                  child: imageUrl.isEmpty
                                      ? Center(
                                          child: Icon(
                                            Icons.water_drop_outlined,
                                            size: 40,
                                            color: colors.primary,
                                          ),
                                        )
                                      : Image.network(
                                          imageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Center(
                                            child: Icon(
                                              Icons.broken_image_outlined,
                                              size: 36,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: OutlinedButton.icon(
                                  key: const Key('product-image-picker'),
                                  onPressed: saving || uploadingImage
                                      ? null
                                      : () async {
                                          final approved = await showDialog<bool>(
                                            context: dialogContext,
                                            builder: (permissionContext) =>
                                                AlertDialog(
                                                  icon: const Icon(
                                                    Icons
                                                        .photo_library_outlined,
                                                  ),
                                                  title: const Text(
                                                    'Allow photo selection?',
                                                  ),
                                                  content: const Text(
                                                    'Aquera will open the system photo picker. Only the image you choose will be uploaded to the product catalog.',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(
                                                            permissionContext,
                                                            false,
                                                          ),
                                                      child: const Text(
                                                        'Not now',
                                                      ),
                                                    ),
                                                    FilledButton(
                                                      onPressed: () =>
                                                          Navigator.pop(
                                                            permissionContext,
                                                            true,
                                                          ),
                                                      child: const Text(
                                                        'Allow and choose',
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                          );
                                          if (approved != true ||
                                              !dialogContext.mounted) {
                                            return;
                                          }
                                          setDialogState(() {
                                            uploadingImage = true;
                                            uploadError = null;
                                          });
                                          try {
                                            final url = await _imageUploader
                                                .pickAndUpload();
                                            if (url != null &&
                                                dialogContext.mounted) {
                                              setDialogState(
                                                () => imageUrl = url,
                                              );
                                            }
                                          } on ProductImageUploadException catch (
                                            error
                                          ) {
                                            if (dialogContext.mounted) {
                                              setDialogState(
                                                () =>
                                                    uploadError = error.message,
                                              );
                                            }
                                          } on PlatformException {
                                            if (dialogContext.mounted) {
                                              setDialogState(
                                                () => uploadError = 'Could not open the image picker. Check app permissions and try again.',
                                              );
                                            }
                                          } on Exception {
                                            if (dialogContext.mounted) {
                                              setDialogState(
                                                () => uploadError = 'The image could not be uploaded. Check your connection and try again.',
                                              );
                                            }
                                          } finally {
                                            if (dialogContext.mounted) {
                                              setDialogState(
                                                () => uploadingImage = false,
                                              );
                                            }
                                          }
                                        },
                                  icon: uploadingImage
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.add_photo_alternate_outlined,
                                        ),
                                  label: Text(
                                    uploadingImage
                                        ? 'Uploading image...'
                                        : imageUrl.isEmpty
                                        ? 'Add Product Image'
                                        : 'Change Product Image',
                                  ),
                                ),
                              ),
                              if (uploadError != null) ...[
                                const SizedBox(height: 4),
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    uploadError!,
                                    style: TextStyle(color: colors.error),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        fieldSpacing,
                        TextFormField(
                          key: const Key('product-name-field'),
                          controller: name,
                          maxLength: 120,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Product Name',
                            counterText: '',
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) return 'Enter a product name.';
                            if (text.length > 120) {
                              return 'Use 120 characters or fewer.';
                            }
                            return null;
                          },
                        ),
                        fieldSpacing,
                        TextFormField(
                          key: const Key('product-size-field'),
                          controller: size,
                          maxLength: 40,
                          textCapitalization: TextCapitalization.none,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Water Size',
                            hintText: 'e.g. 3-gallon or 750 mL',
                            helperText: 'Enter gallons or mL; volume is calculated automatically.',
                            counterText: '',
                          ),
                          validator: (value) {
                            final enteredSize = value?.trim() ?? '';
                            if (enteredSize.isEmpty) {
                              return 'Enter a water size.';
                            }
                            if (enteredSize.length > 40) {
                              return 'Use 40 characters or fewer.';
                            }
                            final enteredVolume =
                                Product.volumeMilliGallonsForSize(
                                  enteredSize,
                                ) ??
                                (enteredSize == product?.size
                                    ? product?.volumeMilliGallons
                                    : null);
                            if (enteredVolume == null) {
                              return 'Use a size such as 3-gallon or 750 mL.';
                            }
                            final normalized = Product.normalizeSizeLabel(
                              enteredSize,
                            );
                            final alreadyExists = provider.allProducts.any((
                              existing,
                            ) {
                              if (existing.id == product?.id) return false;
                              return Product.normalizeSizeLabel(
                                        existing.size,
                                      ) ==
                                      normalized ||
                                  existing.volumeMilliGallons == enteredVolume;
                            });
                            return alreadyExists
                                ? 'Water size has been created.'
                                : null;
                          },
                        ),
                        fieldSpacing,
                        TextFormField(
                          key: const Key('product-price-field'),
                          controller: price,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Refill Price (PHP)',
                            prefixText: '₱ ',
                            helperText: 'Price per refill.',
                          ),
                          validator: (value) {
                            final amount = double.tryParse(value ?? '');
                            if (amount == null ||
                                !amount.isFinite ||
                                amount < 0) {
                              return 'Enter a valid non-negative price.';
                            }
                            if (amount == 0 && available) {
                              return 'Disable customer orders to use a zero refill price.';
                            }
                            return null;
                          },
                        ),
                        fieldSpacing,
                        TextFormField(
                          key: const Key('product-container-price-field'),
                          controller: containerPrice,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'New Container Price (PHP)',
                            prefixText: '₱ ',
                            helperText: 'Optional. Leave blank if not sold.',
                          ),
                          validator: (value) {
                            final text = value?.trim() ?? '';
                            if (text.isEmpty) return null;
                            final amount = double.tryParse(text);
                            return amount == null ||
                                    !amount.isFinite ||
                                    amount < 0
                                ? 'Enter a valid non-negative price.'
                                : null;
                          },
                        ),
                        fieldSpacing,
                        TextFormField(
                          key: const Key('product-description-field'),
                          controller: description,
                          maxLength: 1000,
                          maxLines: 2,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Description',
                            helperText: 'Optional. Up to 1,000 characters.',
                          ),
                          validator: (value) => (value?.length ?? 0) > 1000
                              ? 'Use 1,000 characters or fewer.'
                              : null,
                        ),
                        SwitchListTile.adaptive(
                          key: const Key('product-availability-switch'),
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Available for Customer Orders'),
                          subtitle: archived
                              ? const Text(
                                  'Restore this product before enabling orders.',
                                )
                              : null,
                          value: available,
                          onChanged: saving || archived
                              ? null
                              : (value) =>
                                    setDialogState(() => available = value),
                        ),
                        if (saveError != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            saveError!,
                            style: TextStyle(color: colors.error),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: saving || uploadingImage
                      ? null
                      : () async {
                          if (saving || uploadingImage) return;
                          if (!formKey.currentState!.validate()) return;
                          setDialogState(() {
                            saving = true;
                            saveError = null;
                          });
                          final enteredSize = size.text.trim();
                          final containerAmount = double.tryParse(
                            containerPrice.text.trim(),
                          );
                          final success = await provider.saveProduct(
                            Product(
                              id: product?.id ?? '',
                              name: name.text.trim(),
                              type: 'purified',
                              size: enteredSize,
                              waterVolumeMilliGallons:
                                  Product.volumeMilliGallonsForSize(
                                    enteredSize,
                                  ) ??
                                  (enteredSize == product?.size
                                      ? product?.volumeMilliGallons
                                      : null),
                              description: description.text.trim(),
                              price: double.parse(price.text),
                              containerPrice:
                                  containerAmount == null ||
                                      containerAmount == 0
                                  ? null
                                  : containerAmount,
                              imageUrl: imageUrl,
                              available: available,
                              archived: archived,
                            ),
                          );
                          if (!dialogContext.mounted) return;
                          if (success) {
                            Navigator.pop(dialogContext, true);
                          } else {
                            setDialogState(() {
                              saving = false;
                              saveError =
                                  provider.error ?? 'Unable to save product.';
                            });
                          }
                        },
                  icon: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(saving ? 'Saving...' : 'Save product'),
                ),
              ],
            );
          },
        ),
      );

      if (saved == true && context.mounted) {
        await showAppFeedback(
          context,
          title: product == null ? 'Product added' : 'Product updated',
          message: '${name.text.trim()} is saved in the catalog.',
        );
      }
    } finally {
      name.dispose();
      description.dispose();
      size.dispose();
      price.dispose();
      containerPrice.dispose();
    }
  }

  Future<void> _setAvailability(
    BuildContext context,
    Product product,
    bool available,
  ) async {
    if (available && !product.hasValidCatalogData) {
      await showAppFeedback(
        context,
        title: 'Product is not ready',
        message: 'Set a valid water size and a positive refill price before enabling this product.',
        isError: true,
      );
      return;
    }
    final provider = context.read<ProductProvider>();
    final success = await provider.setAvailable(product.id, available);
    if (!context.mounted) return;
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${product.name} ${available ? 'enabled' : 'disabled'}.',
          ),
        ),
      );
      return;
    }
    await showAppFeedback(
      context,
      title: 'Availability not updated',
      message: provider.error ?? 'Please try again.',
      isError: true,
    );
  }

  Future<void> _setArchived(
    BuildContext context,
    Product product,
    bool archived,
  ) async {
    if (archived) {
      final confirmed = await showConfirmationDialog(
        context,
        title: 'Archive ${product.name}?',
        message: 'This product will be hidden from customers and can no longer be ordered. Existing order records will remain unchanged.',
        confirmLabel: 'Archive product',
        destructive: true,
      );
      if (!confirmed || !context.mounted) return;
    }

    final provider = context.read<ProductProvider>();
    final success = await provider.setArchived(product.id, archived);
    if (!context.mounted) return;
    await showAppFeedback(
      context,
      title: success
          ? archived
                ? 'Product archived'
                : 'Product restored'
          : 'Archive status not changed',
      message: success
          ? archived
                ? '${product.name} is hidden from the customer catalog.'
                : '${product.name} is back in the catalog.'
          : provider.error ?? 'Please try again.',
      isError: !success,
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  final bool enabled;
  final VoidCallback onEdit;
  final ValueChanged<bool> onAvailabilityChanged;
  final VoidCallback onArchive;
  final VoidCallback onRestore;

  const _ProductCard({
    required this.product,
    required this.enabled,
    required this.onEdit,
    required this.onAvailabilityChanged,
    required this.onArchive,
    required this.onRestore,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        leading: _ProductImage(url: product.imageUrl),
        title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              product.hasSupportedSize ? product.sizeLabel : 'Size needs setup',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Refill PHP ${product.price.toStringAsFixed(2)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (product.containerPrice != null)
              Text(
                'Container PHP ${product.containerPrice!.toStringAsFixed(2)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (product.archived)
              const Text('Archived')
            else if (product.description.isNotEmpty)
              Text(
                product.description,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        isThreeLine: true,
        trailing: SizedBox(
          width: 112,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (!product.archived)
                Semantics(
                  label: 'Available for customer orders',
                  child: Switch.adaptive(
                    value: product.available,
                    onChanged: enabled ? onAvailabilityChanged : null,
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.inventory_2_outlined),
                ),
              PopupMenuButton<String>(
                enabled: enabled,
                tooltip: 'Product actions',
                onSelected: (action) {
                  if (action == 'edit') {
                    onEdit();
                  } else if (action == 'archive') {
                    onArchive();
                  } else {
                    onRestore();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit_outlined),
                      title: Text('Edit product'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  PopupMenuItem(
                    value: product.archived ? 'restore' : 'archive',
                    child: ListTile(
                      leading: Icon(
                        product.archived
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                      ),
                      title: Text(
                        product.archived ? 'Restore product' : 'Archive',
                      ),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductImage extends StatelessWidget {
  final String url;

  const _ProductImage({required this.url});

  @override
  Widget build(BuildContext context) {
    final fallback = DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const SizedBox(
        width: 56,
        height: 56,
        child: Icon(Icons.water_drop_outlined),
      ),
    );
    if (url.isEmpty) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _ProductLoadError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ProductLoadError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            size: 40,
            color: Theme.of(context).colorScheme.error,
          ),
          const SizedBox(height: 12),
          const Text(
            'Products could not be loaded.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class _ProductErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ProductErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.errorContainer,
    child: ListTile(
      dense: true,
      leading: const Icon(Icons.error_outline),
      title: Text(message, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: TextButton(onPressed: onRetry, child: const Text('Retry')),
    ),
  );
}

class _EmptyProducts extends StatelessWidget {
  final bool hasProducts;
  final VoidCallback onAdd;
  final VoidCallback onClear;

  const _EmptyProducts({
    required this.hasProducts,
    required this.onAdd,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            hasProducts ? Icons.search_off : Icons.water_drop_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(height: 12),
          Text(
            hasProducts
                ? 'No products match these filters.'
                : 'Your product catalog is empty.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          if (hasProducts)
            OutlinedButton(
              onPressed: onClear,
              child: const Text('Clear filters'),
            )
          else
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Add your first product'),
            ),
        ],
      ),
    ),
  );
}
