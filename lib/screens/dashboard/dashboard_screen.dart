import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/project_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/report_provider.dart';
import '../../models/user.dart';
import '../projects/project_detail_screen.dart';
import '../forms/add_expense_screen.dart';
import '../reports/add_impact_report_screen.dart';
import '../expenses/expense_detail_screen.dart';
import '../reports/impact_report_detail_screen.dart';
import '../shared/sync_status_widget.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedTab = 0;
  bool _redirectedToLogin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>(() async {
        final authProvider = Provider.of<AuthProvider>(context, listen: false);
        final token = authProvider.token;
        if (token != null) {
          final isAdmin =
              (authProvider.user?.role ?? '').toUpperCase() == 'ADMIN';
          final projectProvider =
              Provider.of<ProjectProvider>(context, listen: false);
          await projectProvider.loadProjects(
            token,
            userId: isAdmin ? null : authProvider.user?.id,
          );
          final allowedProjectIds = isAdmin
              ? null
              : projectProvider.projects
                  .map((p) => p.id)
                  .whereType<int>()
                  .toSet();
          Provider.of<ExpenseProvider>(context, listen: false)
              .loadExpenses(token, allowedProjectIds: allowedProjectIds);
          Provider.of<ReportProvider>(context, listen: false)
              .loadReports(token, allowedProjectIds: allowedProjectIds);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthProvider, User?>((p) => p.user);
    final token = context.select<AuthProvider, String?>((p) => p.token);

    if (user == null || token == null) {
      if (!_redirectedToLogin) {
        _redirectedToLogin = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Navigator.pushReplacementNamed(context, '/login');
          }
        });
      }
      return const Scaffold(body: SizedBox.expand());
    }

    late final Widget body;
    FloatingActionButton? fab;
    switch (_selectedTab) {
      case 0:
        body = _OverviewTab(user: user);
        break;
      case 1:
        body = const _ProjectsTab();
        break;
      case 2:
        body = const _ExpensesTab();
        fab = FloatingActionButton(
          heroTag: 'fab-expense',
          backgroundColor: const Color(0xFF009639),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) => AddExpenseScreen(
                projects: Provider.of<ProjectProvider>(context, listen: false)
                    .projects,
              ),
            ),
          ),
          child: const Icon(Icons.add),
        );
        break;
      case 3:
        body = const _ReportsTab();
        fab = FloatingActionButton(
          heroTag: 'fab-report',
          backgroundColor: const Color(0xFF009639),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) => AddImpactReportScreen(
                projects: Provider.of<ProjectProvider>(context, listen: false)
                    .projects,
              ),
            ),
          ),
          child: const Icon(Icons.add),
        );
        break;
      default:
        body = _OverviewTab(user: user);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('NGO Agent'),
        backgroundColor: const Color(0xFF009639),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.person),
            onPressed: () => Navigator.pushNamed(context, '/profile'),
          ),
        ],
      ),
      body: body,
      floatingActionButton: fab,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTab,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFF009639),
        unselectedItemColor: Colors.grey[400],
        onTap: (index) {
          setState(() => _selectedTab = index);
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Tableau de bord',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment),
            label: 'Projets',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt),
            label: 'Dépenses',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assessment),
            label: 'Rapports',
          ),
        ],
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final User? user;

  const _OverviewTab({required this.user});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _WelcomeCard(user: user),
          const SizedBox(height: 24),
          const Text(
            'Actions Rapides',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _QuickAction(
                  label: 'Ajouter Dépense',
                  icon: Icons.add_shopping_cart,
                  color: Colors.orange,
                  onTap: () {
                    final projects =
                        Provider.of<ProjectProvider>(context, listen: false)
                            .projects;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) => AddExpenseScreen(projects: projects),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _QuickAction(
                  label: 'Créer Rapport',
                  icon: Icons.post_add,
                  color: Colors.teal,
                  onTap: () {
                    final projects =
                        Provider.of<ProjectProvider>(context, listen: false)
                            .projects;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (ctx) =>
                            AddImpactReportScreen(projects: projects),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const SyncStatusWidget(),
          const SizedBox(height: 24),
          const Text(
            'Vue d\'ensemble',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Selector<ProjectProvider, int>(
                  selector: (context, p) => p.projects.length,
                  builder: (context, count, child) => _StatCard(
                    label: 'Projets',
                    value: count.toString(),
                    icon: Icons.folder,
                    color: Colors.blue,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Selector<ExpenseProvider, int>(
                  selector: (context, p) => p.expenses.length,
                  builder: (context, count, child) => _StatCard(
                    label: 'Dépenses',
                    value: count.toString(),
                    icon: Icons.receipt,
                    color: Colors.orange,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Selector<ReportProvider, int>(
                  selector: (context, p) => p.reports.length,
                  builder: (context, count, child) => _StatCard(
                    label: 'Rapports',
                    value: count.toString(),
                    icon: Icons.assessment,
                    color: Colors.teal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Text(
            'Projets Récents',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Consumer<ProjectProvider>(
            builder: (context, projectProvider, _) {
              if (projectProvider.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (projectProvider.projects.isEmpty) {
                return const _EmptyState(
                  message: 'Aucun projet assigné',
                  icon: Icons.folder_off,
                );
              }
              final recentCount =
                  projectProvider.projects.length > 3 ? 3 : projectProvider.projects.length;
              return Column(
                children: List.generate(recentCount, (index) {
                  final project = projectProvider.projects[index];
                  return Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.folder,
                        color: Color(0xFFFFD700),
                      ),
                      title: Text(
                        project.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        project.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) =>
                              ProjectDetailScreen(project: project),
                        ),
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProjectsTab extends StatelessWidget {
  const _ProjectsTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<ProjectProvider>(
      builder: (context, projectProvider, _) {
        if (projectProvider.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (projectProvider.projects.isEmpty) {
          return const _EmptyState(
            message: 'Aucun projet assigné',
            icon: Icons.folder_off,
          );
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: projectProvider.projects.map((project) {
            final statusLabel = project.status.toString().split('.').last;
            return Card(
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF009639).withAlpha(11),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Icon(Icons.folder, color: Color(0xFFFFD700)),
                ),
                title: Text(
                  project.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(project.location),
                trailing: Chip(
                  label: Text(statusLabel),
                  backgroundColor: _getStatusColor(statusLabel).withAlpha(51),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => ProjectDetailScreen(project: project),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _ExpensesTab extends StatelessWidget {
  const _ExpensesTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<ExpenseProvider>(
      builder: (context, expenseProvider, _) {
        if (expenseProvider.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (expenseProvider.expenses.isEmpty) {
          return const _EmptyState(
            message: 'Aucune dépense enregistrée',
            icon: Icons.receipt,
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: expenseProvider.expenses.length,
          itemBuilder: (context, index) {
            final expense = expenseProvider.expenses[index];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.receipt, color: Colors.orange),
                title: Text(
                  expense.description,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${expense.amount.toStringAsFixed(0)} FCFA'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ExpenseDetailScreen(expense: expense),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _ReportsTab extends StatelessWidget {
  const _ReportsTab();

  @override
  Widget build(BuildContext context) {
    return Consumer<ReportProvider>(
      builder: (context, reportProvider, _) {
        if (reportProvider.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (reportProvider.reports.isEmpty) {
          return const _EmptyState(
            message: 'Aucun rapport créé',
            icon: Icons.assessment,
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: reportProvider.reports.length,
          itemBuilder: (context, index) {
            final report = reportProvider.reports[index];
            return Card(
              child: ListTile(
                leading: const Icon(Icons.assessment, color: Colors.teal),
                title: Text(
                  report.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text('${report.beneficiariesCount} bénéficiaires'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          ImpactReportDetailScreen(report: report),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  final User? user;

  const _WelcomeCard({required this.user});

  @override
  Widget build(BuildContext context) {
    final displayName = user?.email.split('@')[0].toUpperCase() ?? 'AGENT';
    final role = user?.role ?? 'Agent';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 17.0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF009639).withAlpha(40),
            const Color(0xFF009639).withAlpha(40)
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const CircleAvatar(
            radius: 30,
            backgroundColor: Colors.green,
            child: Icon(Icons.person, size: 30, color: Colors.white),
          ),
          const SizedBox(height: 12),
          Text(
            'Bienvenue, $displayName',
            style: const TextStyle(
              color: Colors.green,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rôle: $role',
            style: TextStyle(
              color: Colors.green.withAlpha(204),
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withAlpha(26),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withAlpha(77)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withAlpha(26),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withAlpha(77)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: color,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const _EmptyState({required this.message, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey.withAlpha(128)),
          const SizedBox(height: 16),
          Text(message, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}

Color _getStatusColor(String status) {
  switch (status.toLowerCase()) {
    case 'active':
    case 'actif':
      return Colors.green;
    case 'planned':
    case 'planifié':
      return Colors.blue;
    case 'paused':
    case 'en pause':
      return Colors.orange;
    case 'completed':
    case 'complété':
      return Colors.grey;
    case 'cancelled':
    case 'annulé':
      return Colors.red;
    default:
      return Colors.grey;
  }
}
