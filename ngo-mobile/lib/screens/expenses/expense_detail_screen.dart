import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';

import '../../models/expense.dart';

class ExpenseDetailScreen extends StatelessWidget {
  final Expense expense;

  const ExpenseDetailScreen({super.key, required this.expense});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails de la Dépense'),
        backgroundColor: const Color(0xFF009639),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Amount Card
            Card(
              elevation: 2,
              color: const Color(0xFF009639),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Montant',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${expense.amount.toStringAsFixed(2)} FCFA',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Receipt photo (if available)
            if (expense.receiptUrl != null && expense.receiptUrl!.isNotEmpty)
              _buildSection(
                'Reçu',
                [
                  Card(
                    elevation: 1,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _buildReceiptImage(expense.receiptUrl!),
                    ),
                  ),
                ],
              ),
            if (expense.receiptUrl != null && expense.receiptUrl!.isNotEmpty)
              const SizedBox(height: 20),
            // Info Section
            _buildSection(
              'Informations',
              [
                if (expense.projectName != null &&
                    expense.projectName!.isNotEmpty)
                  _buildRow('Projet', expense.projectName!)
                else if (expense.projectId > 0)
                  _buildRow('Projet', 'Projet #${expense.projectId}'),
                _buildRow('Description', expense.description),
                _buildRow(
                  'Date',
                  DateFormat('dd/MM/yyyy').format(expense.date),
                ),
                _buildRow(
                  'Heure',
                  DateFormat('HH:mm').format(expense.createdAt ?? expense.date),
                ),
                if (expense.budgetCategoryName != null &&
                    expense.budgetCategoryName!.isNotEmpty)
                  _buildRow(
                    'Catégorie',
                    _formatCategory(expense.budgetCategoryName!),
                  )
                else
                  _buildRow(
                    'Catégorie',
                    'Catégorie #${expense.budgetCategoryId}',
                  ),
                _buildRow(
                  'Montant',
                  '${expense.amount.toStringAsFixed(2)} FCFA',
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Status Section
            _buildSection(
              'Statut',
              [
                _buildStatusChip(expense.status),
              ],
            ),
            const SizedBox(height: 20),
            if (expense.gpsLat != null && expense.gpsLng != null)
              _buildSection(
                'GPS',
                [
                  _buildRow(
                    'Latitude',
                    expense.gpsLat!.toStringAsFixed(6),
                  ),
                  _buildRow(
                    'Longitude',
                    expense.gpsLng!.toStringAsFixed(6),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  Widget _buildRow(String label, String value) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptImage(String pathOrUrl) {
    final bool isNetwork = pathOrUrl.startsWith('http');
    final Widget image = isNetwork
        ? Image.network(
            pathOrUrl,
            fit: BoxFit.cover,
            height: 200,
            width: double.infinity,
            errorBuilder: (context, error, stackTrace) {
              return _buildImageErrorPlaceholder();
            },
          )
        : Image.file(
            File(pathOrUrl),
            fit: BoxFit.cover,
            height: 200,
            width: double.infinity,
            errorBuilder: (context, error, stackTrace) {
              return _buildImageErrorPlaceholder();
            },
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: image,
    );
  }

  Widget _buildImageErrorPlaceholder() {
    return Container(
      height: 200,
      width: double.infinity,
      color: Colors.grey.withAlpha(51),
      alignment: Alignment.center,
      child: const Text(
        'Impossible de charger le reçu',
        style: TextStyle(fontSize: 12, color: Colors.grey),
      ),
    );
  }

  Widget _buildStatusChip(String? status) {
    final normalized = (status ?? 'PENDING').toUpperCase();
    late final Color color;
    late final String label;
    switch (normalized) {
      case 'APPROVED':
        color = Colors.green;
        label = 'Approuvée';
        break;
      case 'REJECTED':
        color = Colors.red;
        label = 'Rejetée';
        break;
      default:
        color = Colors.blue;
        label = 'En attente';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
        border: Border.all(color: color),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
    );
  }

  String _formatCategory(String value) {
    if (value.isEmpty) return value;
    final lower = value.toLowerCase();
    return lower[0].toUpperCase() + lower.substring(1);
  }
}
