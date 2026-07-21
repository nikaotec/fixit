import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fixit/theme/app_colors.dart';
import 'package:fixit/theme/app_typography.dart';
import 'package:fixit/widgets/neumorphic_container.dart';
import 'package:fixit/providers/user_provider.dart';
import 'package:fixit/models/company_subscription.dart';

class PremiumPaywallScreen extends StatefulWidget {
  const PremiumPaywallScreen({super.key});

  @override
  State<PremiumPaywallScreen> createState() => _PremiumPaywallScreenState();
}

class _PremiumPaywallScreenState extends State<PremiumPaywallScreen> {
  SaaSPlan _selectedPlan = SaaSPlan.pro;
  bool _isProcessing = false;

  Future<void> _simulatePurchase(BuildContext context, UserProvider userProvider) async {
    setState(() => _isProcessing = true);

    try {
      if (userProvider.companyId == null) {
        await userProvider.fetchUserProfile();
      }

      var companyId = userProvider.companyId;
      if (companyId == null) {
        final userId = userProvider.id;
        if (userId != null) {
          final compDoc = await FirebaseFirestore.instance.collection('companies').add({
            'name': 'Empresa Principal',
            'createdAt': FieldValue.serverTimestamp(),
            'ownerId': userId,
          });
          companyId = compDoc.id;
          await FirebaseFirestore.instance.collection('users').doc(userId).set({
            'companyId': companyId,
          }, SetOptions(merge: true));
          await userProvider.fetchUserProfile();
        }
      }

      if (companyId == null) {
        if (mounted) {
          setState(() => _isProcessing = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Erro: Empresa não identificada para este usuário.')),
          );
        }
        return;
      }

      final expiresAt = DateTime.now().add(const Duration(days: 30));
      await FirebaseFirestore.instance.collection('companies').doc(companyId).set({
        'planType': _selectedPlan.name,
        'status': 'active',
        'expiresAt': Timestamp.fromDate(expiresAt),
      }, SetOptions(merge: true));

      final userId = userProvider.id;
      if (userId != null) {
        await FirebaseFirestore.instance.collection('users').doc(userId).set({
          'subscriptionType': _selectedPlan.name,
          'subscriptionStatus': 'active',
          'subscriptionExpiresAt': Timestamp.fromDate(expiresAt),
        }, SetOptions(merge: true));
      }

      await userProvider.fetchUserProfile();

      if (mounted) {
        setState(() => _isProcessing = false);
        _showSuccessDialog(context);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Falha ao atualizar plano: $e')),
        );
      }
    }
  }

  void _showSuccessDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: isDark ? AppColors.slate900 : Colors.white,
          title: Row(
            children: [
              const Icon(Icons.stars, color: AppColors.success, size: 28),
              const SizedBox(width: 8),
              const Text('Assinatura Ativa!', style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Parabéns! O plano ${_selectedPlan.name.toUpperCase()} agora está ativo para toda a sua empresa.',
                style: AppTypography.bodyText,
              ),
              const SizedBox(height: 12),
              const Text(
                'Todos os recursos premium correspondentes foram desbloqueados em tempo real.',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx); // Fecha modal de sucesso
                Navigator.pop(context); // Retorna da tela de Paywall
              },
              child: const Text(
                'Começar a Usar',
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final currentSub = userProvider.companySubscription;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDarkTheme : AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text('Plano de Assinatura'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : AppColors.slate900,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Cabeçalho Promocional
            const Icon(Icons.workspace_premium, size: 64, color: AppColors.primary),
            const SizedBox(height: 8),
            Text(
              'Eleve o nível do seu negócio',
              style: AppTypography.headline2.copyWith(
                color: isDark ? Colors.white : AppColors.slate900,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Escolha o plano ideal para gerenciar suas equipes de manutenção.',
              style: AppTypography.bodyText.copyWith(
                color: isDark ? AppColors.slate300 : AppColors.slate600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Planos
            _buildPlanCard(
              title: 'Bronze (Gratuito)',
              price: 'R\$ 0,00',
              subtitle: 'Ideal para testes e autônomos',
              plan: SaaSPlan.free,
              isCurrent: currentSub.planType == SaaSPlan.free,
              isDark: isDark,
              features: [
                'Até 2 equipamentos',
                'Até 5 ordens de serviço por mês',
                'Checklist padrão',
              ],
            ),
            const SizedBox(height: 16),

            _buildPlanCard(
              title: 'Silver (Profissional)',
              price: 'R\$ 99,90/mês',
              subtitle: 'Para pequenas e médias equipes',
              plan: SaaSPlan.pro,
              isCurrent: currentSub.planType == SaaSPlan.pro,
              isDark: isDark,
              isPopular: true,
              features: [
                'Equipamentos e OS ilimitados',
                'Resumos de Manutenção por Inteligência Artificial',
                'Bypass de GPS Manual com justificativa',
                'Assinatura digital na tela',
              ],
            ),
            const SizedBox(height: 16),

            _buildPlanCard(
              title: 'Gold (Corporativo)',
              price: 'R\$ 249,90/mês',
              subtitle: 'Para grandes operações industriais',
              plan: SaaSPlan.business,
              isCurrent: currentSub.planType == SaaSPlan.business,
              isDark: isDark,
              features: [
                'Tudo do plano Profissional',
                'Rastreamento Geográfico do Técnico para Clientes',
                'Logotipo Customizado nos PDFs de relatórios',
                'Suporte prioritário 24/7',
              ],
            ),
            const SizedBox(height: 32),

            // Comparativo de Recursos
            Text(
              'Tabela Comparativa',
              style: AppTypography.subtitle1.copyWith(
                color: isDark ? Colors.white : AppColors.slate900,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            _buildComparisonTable(isDark),
            const SizedBox(height: 40),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (currentSub.planType == _selectedPlan)
                NeumorphicContainer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    alignment: Alignment.center,
                    child: Text(
                      'Este é o seu plano atual',
                      style: AppTypography.bodyText.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                )
              else
                ElevatedButton(
                  onPressed: _isProcessing ? null : () => _simulatePurchase(context, userProvider),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.slate800,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    elevation: 0,
                  ),
                  child: _isProcessing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          _selectedPlan == SaaSPlan.free
                              ? 'Voltar para o plano Gratuito'
                              : 'Assinar Plano ${_selectedPlan == SaaSPlan.pro ? "Silver" : "Gold"}',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlanCard({
    required String title,
    required String price,
    required String subtitle,
    required SaaSPlan plan,
    required bool isCurrent,
    required bool isDark,
    bool isPopular = false,
    required List<String> features,
  }) {
    final isSelected = _selectedPlan == plan;

    Color borderCol = Colors.transparent;
    if (isSelected) {
      borderCol = AppColors.primary;
    } else if (isCurrent) {
      borderCol = isDark ? AppColors.slate700 : AppColors.slate300;
    }

    return GestureDetector(
      onTap: () {
        setState(() => _selectedPlan = plan);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderCol,
            width: isSelected ? 2.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: NeumorphicContainer(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          child: Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: AppTypography.subtitle2.copyWith(
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : AppColors.slate900,
                      ),
                    ),
                    if (isPopular)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'Mais Popular',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: (isDark ? AppColors.slate800 : AppColors.slate200),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Plano Atual',
                          style: TextStyle(
                            color: isDark ? AppColors.slate300 : AppColors.slate700,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppColors.slate400 : AppColors.slate500,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  price,
                  style: AppTypography.headline2.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const Divider(height: 24),
                ...features.map((f) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle, size: 16, color: AppColors.success),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              f,
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? AppColors.slate300 : AppColors.slate700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildComparisonTable(bool isDark) {
    final rowHeaderStyle = TextStyle(
      fontWeight: FontWeight.bold,
      color: isDark ? Colors.white : AppColors.slate800,
      fontSize: 12,
    );

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.slate900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? AppColors.slate800 : AppColors.slate200),
      ),
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(2.5),
          1: FlexColumnWidth(1),
          2: FlexColumnWidth(1),
          3: FlexColumnWidth(1),
        },
        border: TableBorder.symmetric(
          inside: BorderSide(color: isDark ? AppColors.slate800 : AppColors.slate200),
        ),
        children: [
          // Header
          TableRow(
            decoration: BoxDecoration(
              color: isDark ? AppColors.backgroundDarkTheme : AppColors.slate100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                child: Text('Funcionalidade', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
              ),
              _buildTableHeader('Free'),
              _buildTableHeader('Pro'),
              _buildTableHeader('Biz'),
            ],
          ),
          // Rows
          _buildComparisonRow('Ordens / Mês', 'Até 5', 'Ilimitado', 'Ilimitado', rowHeaderStyle),
          _buildComparisonRow('Equipamentos', 'Até 2', 'Ilimitado', 'Ilimitado', rowHeaderStyle),
          _buildComparisonRow('Resumos de IA', '❌', '✅', '✅', rowHeaderStyle),
          _buildComparisonRow('Bypass de GPS', '❌', '✅', '✅', rowHeaderStyle),
          _buildComparisonRow('Rastreamento', '❌', '❌', '✅', rowHeaderStyle),
          _buildComparisonRow('Logo nos PDFs', '❌', '❌', '✅', rowHeaderStyle),
        ],
      ),
    );
  }

  Widget _buildTableHeader(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
        textAlign: TextAlign.center,
      ),
    );
  }

  TableRow _buildComparisonRow(
    String feature,
    String free,
    String pro,
    String biz,
    TextStyle headerStyle,
  ) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Text(feature, style: headerStyle),
        ),
        _buildComparisonCell(free),
        _buildComparisonCell(pro),
        _buildComparisonCell(biz),
      ],
    );
  }

  Widget _buildComparisonCell(String val) {
    Color? txtColor;
    if (val == '✅') txtColor = AppColors.success;
    if (val == '❌') txtColor = Colors.red;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Text(
        val,
        style: TextStyle(
          fontSize: 12,
          fontWeight: (val == '✅' || val == '❌') ? FontWeight.bold : FontWeight.normal,
          color: txtColor,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }
}
