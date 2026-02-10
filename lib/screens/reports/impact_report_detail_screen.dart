import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';

import '../../models/impact_report.dart';

class ImpactReportDetailScreen extends StatelessWidget {
  final ImpactReport report;

  const ImpactReportDetailScreen({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails du Rapport'),
        backgroundColor: const Color(0xFF009639),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Card(
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      report.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (report.projectName != null &&
                        report.projectName!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        report.projectName!,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ] else if (report.projectId > 0) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Projet #${report.projectId}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      DateFormat('dd MMMM yyyy', 'fr_FR').format(report.date),
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Photos section (if any)
            if (report.photos.isNotEmpty)
              _buildSection('Photos terrain', [
                SizedBox(
                  height: 120,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: report.photos.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final pathOrUrl = report.photos[index];
                      final bool isNetwork = pathOrUrl.startsWith('http');
                      final Widget image = isNetwork
                          ? Image.network(
                              pathOrUrl,
                              width: 120,
                              height: 120,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildPhotoErrorPlaceholder();
                              },
                            )
                          : Image.file(
                              File(pathOrUrl),
                              width: 120,
                              height: 120,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) {
                                return _buildPhotoErrorPlaceholder();
                              },
                            );
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: image,
                      );
                    },
                  ),
                ),
              ]),
            if (report.photos.isNotEmpty) const SizedBox(height: 20),
            // Description
            _buildSection('Description', [
              Text(report.description),
            ]),
            const SizedBox(height: 20),
            // Impact Stats
            _buildSection('Impact', [
              Card(
                elevation: 1,
                color: Color(0xFF009639).withAlpha(26),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Bénéficiaires',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${report.beneficiariesCount} personnes',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF009639),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            // Activities
            _buildSection('Activités Réalisées', [
              Text(report.activitiesDone),
            ]),
            if (report.gpsLat != null && report.gpsLng != null) ...[
              const SizedBox(height: 20),
              _buildSection('GPS', [
                _buildRow('Latitude', report.gpsLat!.toStringAsFixed(6)),
                _buildRow('Longitude', report.gpsLng!.toStringAsFixed(6)),
              ]),
            ],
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

  Widget _buildPhotoErrorPlaceholder() {
    return Container(
      width: 120,
      height: 120,
      color: Colors.grey.withAlpha(51),
      alignment: Alignment.center,
      child: const Icon(
        Icons.broken_image,
        size: 32,
        color: Colors.grey,
      ),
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

}
