import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/expense_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/project_provider.dart';
import 'expense_detail_screen.dart';
import '../../models/expense.dart';

class ExpenseListScreen extends StatefulWidget {
  const ExpenseListScreen({super.key});

  @override
  State<ExpenseListScreen> createState() => _ExpenseListScreenState();
}

class _ExpenseListScreenState extends State<ExpenseListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>(() async {
        final authProvider = context.read<AuthProvider>();
        final token = authProvider.token;
        final expenseProvider = context.read<ExpenseProvider>();
        if (token != null &&
            expenseProvider.expenses.isEmpty &&
            !expenseProvider.loading) {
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
          expenseProvider.loadExpenses(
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
        title: const Text('Mes Dépenses'),
        backgroundColor: const Color(0xFF009639),
      ),
      body: Consumer<ExpenseProvider>(
        builder: (context, expenseProvider, _) {
          if (expenseProvider.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (expenseProvider.expenses.isEmpty) {
            return const Center(child: Text('Aucune dépense enregistrée'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: expenseProvider.expenses.length,
            itemBuilder: (context, index) {
              final expense = expenseProvider.expenses[index];
              return _ExpenseListItem(expense: expense);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          // Naviguer vers AddExpenseScreen
          Navigator.pushNamed(context, '/add-expense');
        },
        backgroundColor: const Color(0xFFE30613),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _ExpenseListItem extends StatelessWidget {
  final Expense expense;

  const _ExpenseListItem({required this.expense});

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
          child: const Icon(Icons.receipt, color: Color(0xFF009639)),
        ),
        title: Text(expense.description),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (expense.projectName != null && expense.projectName!.isNotEmpty)
              Text(
                expense.projectName!,
                style: const TextStyle(fontSize: 12),
              )
            else if (expense.projectId > 0)
              Text(
                'Projet #${expense.projectId}',
                style: const TextStyle(fontSize: 12),
              ),
            Text(
              DateFormat('dd/MM/yyyy').format(expense.date),
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),
          ],
        ),
        trailing: Text(
          '${expense.amount.toStringAsFixed(0)} FCFA',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF009639),
            fontSize: 13,
          ),
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ExpenseDetailScreen(expense: expense),
            ),
          );
        },
      ),
    );
  }
}
