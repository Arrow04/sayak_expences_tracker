import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/linear_percent_indicator.dart';
import '../models/transaction_model.dart';
import '../providers/app_provider.dart';
import '../services/pdf_service.dart';
import '../widgets/custom_widgets.dart';
import 'add_transaction_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DateTime _selectedDate = DateTime.now();
  final PdfService _pdfService = PdfService();

  void _changeMonth(int months) {
    setState(() {
      _selectedDate = DateTime(_selectedDate.year, _selectedDate.month + months);
    });
  }

  List<TransactionModel> _getFilteredTransactions(List<TransactionModel> allTransactions) {
    return allTransactions.where((tx) {
      return tx.date.year == _selectedDate.year && tx.date.month == _selectedDate.month;
    }).toList();
  }

  void _showEditBudgetDialog(AppProvider provider) {
    final controller = TextEditingController(text: provider.monthlyBudget.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Set Monthly Budget', style: TextStyle(color: AppColors.textPrimary)),
        content: CustomTextField(
          controller: controller,
          label: 'Budget Amount (₹)',
          keyboardType: TextInputType.number,
        ),
        actions: [
          TextButton(
            child: Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text('Save'),
            onPressed: () {
              final val = double.tryParse(controller.text);
              if (val != null) {
                provider.setBudget(val);
                Navigator.pop(context);
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Dashboard', style: GoogleFonts.poppins(color: AppColors.textPrimary)),
        backgroundColor: AppColors.background,
        elevation: 0,
        actions: [
          Consumer<AppProvider>(
             builder: (context, provider, _) {
               return IconButton(
                 icon: Icon(Icons.picture_as_pdf, color: AppColors.textPrimary),
                 tooltip: 'Export PDF',
                 onPressed: () {
                   final filtered = _getFilteredTransactions(provider.transactions);
                   final income = filtered.where((t) => t.type == TransactionType.income).fold(0.0, (s, t) => s + t.amount);
                   final expense = filtered.where((t) => t.type == TransactionType.expense).fold(0.0, (s, t) => s + t.amount);
                   _pdfService.generateTransactionPdf(filtered, income, expense);
                 },
               );
             }
          ),
          IconButton(
            icon: Icon(Icons.logout, color: AppColors.textPrimary),
            onPressed: () => Provider.of<AppProvider>(context, listen: false).logOut(),
          ),
        ],
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          final filteredTransactions = _getFilteredTransactions(provider.transactions);
          final totalIncome = filteredTransactions
              .where((tx) => tx.type == TransactionType.income)
              .fold(0.0, (sum, tx) => sum + tx.amount);
          final totalExpense = filteredTransactions
              .where((tx) => tx.type == TransactionType.expense)
              .fold(0.0, (sum, tx) => sum + tx.amount);
          final totalBalance = totalIncome - totalExpense;
          
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildMonthSelector(),
              const SizedBox(height: 24),
              _buildBudgetProgress(provider, totalExpense),
              const SizedBox(height: 24),
              _buildSummaryCards(totalBalance, totalIncome, totalExpense),
              const SizedBox(height: 24),
              _buildChart(totalIncome, totalExpense),
              const SizedBox(height: 24),
              Text(
                'Transactions',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              if (filteredTransactions.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Text(
                      'No transactions for this month',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                )
              else
                ...filteredTransactions.map((tx) => TransactionCard(
                  title: tx.title,
                  amount: tx.amount,
                  date: DateFormat('MMM d • h:mm a').format(tx.date),
                  isIncome: tx.type.name == 'income',
                  onDelete: () => provider.deleteTransaction(tx.id),
                )),
              const SizedBox(height: 80), // Fab space
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AddTransactionScreen()),
          );
        },
        backgroundColor: AppColors.primary,
        child: Icon(Icons.add),
      ),
    );
  }

  Widget _buildMonthSelector() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: Icon(Icons.arrow_back_ios, color: AppColors.primary),
          onPressed: () => _changeMonth(-1),
        ),
        Text(
          DateFormat('MMMM yyyy').format(_selectedDate),
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        IconButton(
          icon: Icon(Icons.arrow_forward_ios, color: AppColors.primary),
          onPressed: () => _changeMonth(1),
        ),
      ],
    );
  }

  Widget _buildBudgetProgress(AppProvider provider, double currentExpense) {
    double percent = (currentExpense / provider.monthlyBudget).clamp(0.0, 1.0);
    Color progressColor = percent < 0.7 
        ? AppColors.income 
        : percent < 0.9 
            ? Colors.orange 
            : AppColors.expense;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Monthly Budget', 
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14)
              ),
              GestureDetector(
                onTap: () => _showEditBudgetDialog(provider),
                child: Row(
                  children: [
                     Icon(Icons.edit, size: 14, color: AppColors.primary),
                     const SizedBox(width: 4),
                     Text(
                       'Edit', 
                       style: TextStyle(color: AppColors.primary, fontSize: 12)
                     ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '₹${currentExpense.toStringAsFixed(0)}',
                style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 16),
              ),
              Text(
                ' / ₹${provider.monthlyBudget.toStringAsFixed(0)}',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearPercentIndicator(
             lineHeight: 12.0,
             percent: percent,
             backgroundColor: Colors.grey[800],
             progressColor: progressColor,
             barRadius: const Radius.circular(6),
             padding: EdgeInsets.zero,
             animation: true,
          ),
          const SizedBox(height: 8),
          Text(
            percent >= 1.0 ? 'Budget Exceeded!' : '${((1-percent)*100).toStringAsFixed(0)}% remaining',
            style: TextStyle(
              color: percent >= 1.0 ? AppColors.error : AppColors.textSecondary,
              fontSize: 12
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(double balance, double income, double expense) {
    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            title: 'Balance',
            amount: balance,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            children: [
              _SummaryCard(
                title: 'Income',
                amount: income,
                color: AppColors.income,
                isSmall: true,
              ),
              const SizedBox(height: 12),
              _SummaryCard(
                title: 'Expense',
                amount: expense,
                color: AppColors.expense,
                isSmall: true,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChart(double income, double expense) {
    final total = income + expense;
    
    if (total == 0) return const SizedBox.shrink();

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: PieChart(
              PieChartData(
                sectionsSpace: 0,
                centerSpaceRadius: 40,
                sections: [
                  PieChartSectionData(
                    color: AppColors.income,
                    value: income,
                    title: '${((income/total)*100).toStringAsFixed(0)}%',
                    radius: 50,
                    titleStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  PieChartSectionData(
                    color: AppColors.expense,
                    value: expense,
                    title: '${((expense/total)*100).toStringAsFixed(0)}%',
                    radius: 50,
                    titleStyle: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _LegendItem(color: AppColors.income, text: 'Income'),
              const SizedBox(height: 8),
              _LegendItem(color: AppColors.expense, text: 'Expense'),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final double amount;
  final Color color;
  final bool isSmall;

  const _SummaryCard({
    required this.title,
    required this.amount,
    required this.color,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(isSmall ? 12 : 16),
      height: isSmall ? 80 : 172,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            title,
            style: TextStyle(color: AppColors.textSecondary, fontSize: isSmall ? 12 : 14),
          ),
          const SizedBox(height: 8),
          Text(
            '₹${amount.toStringAsFixed(2)}',
            style: GoogleFonts.poppins(
              color: color,
              fontSize: isSmall ? 18 : 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String text;

  const _LegendItem({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 8),
        Text(text, style: TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}
