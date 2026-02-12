import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/report_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/project_provider.dart';
import 'impact_report_detail_screen.dart';
import '../../models/impact_report.dart';

class ImpactReportListScreen extends StatefulWidget {
  const ImpactReportListScreen({super.key});

  @override
  State<ImpactReportListScreen> createState() => _ImpactReportListScreenState();
}

class _ImpactReportListScreenState extends State<ImpactReportListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>(() async {
        final authProvider = context.read<AuthProvider>();
        final token = authProvider.token;
        final reportProvider = context.read<ReportProvider>();
        if (token != null &&
            reportProvider.reports.isEmpty &&
            !reportProvider.loading) {
          final isAdmin =
              (authProvider.user?.role ?? '').toUpperCase() == 'ADMIN';
          final projectProvider = context.read<ProjectProvider>();
          if (projectProvider.projects.isEmpty && !projectProvider.loading) {
            await projectProvider.loadProjects(
              token,
              userId: isAdmin ? null : authProvider.user?.id,
            );
          }
          final allowedProjectIds = isAdmin
              ? null
              : projectProvider.projects
                  .map((p) => p.id)
                  .whereType<int>()
                  .toSet();
          reportProvider.loadReports(
            token,
            allowedProjectIds: allowedProjectIds,
          );
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rapports d\'Impact'),
        backgroundColor: const Color(0xFF009639),
      ),
      body: Consumer<ReportProvider>(
        builder: (context, reportProvider, _) {
          if (reportProvider.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (reportProvider.reports.isEmpty) {
            return const Center(child: Text('Aucun rapport enregistré'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: reportProvider.reports.length,
            itemBuilder: (context, index) {
              final report = reportProvider.reports[index];
              return _ReportListItem(report: report);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, '/add-report');
        },
        backgroundColor: const Color(0xFFE30613),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ReportListItem extends StatelessWidget {
  final ImpactReport report;

  const _ReportListItem({required this.report});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: const Color(0xFF009639).withAlpha(51),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.assessment, color: Color(0xFF009639)),
        ),
        title: Text(report.title),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            if (report.projectName != null && report.projectName!.isNotEmpty)
              Text(
                report.projectName!,
                style: const TextStyle(fontSize: 12),
              )
            else if (report.projectId > 0)
              Text(
                'Projet #${report.projectId}',
                style: const TextStyle(fontSize: 12),
              ),
            Text(
              '${report.beneficiariesCount} bénéficiaires',
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              DateFormat('dd/MM/yyyy').format(report.date),
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ImpactReportDetailScreen(report: report),
            ),
          );
        },
      ),
    );
  }
}
