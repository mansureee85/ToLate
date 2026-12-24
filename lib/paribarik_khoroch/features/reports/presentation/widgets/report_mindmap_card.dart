import 'package:flutter/material.dart';
import 'report_infographic_painters.dart';

class InfographicNode {
  final String label;
  final String value;
  final double amount;
  final Color color;
  final IconData? icon;
  final List<InfographicNode> subItems;

  const InfographicNode({
    required this.label,
    required this.value,
    required this.amount,
    required this.color,
    this.icon,
    this.subItems = const [],
  });
}

/// 1. PowerPoint Split Fork Diagram — Total Expense -> Family + Office
class ExpenseForkDiagramCard extends StatelessWidget {
  final String totalValue;
  final InfographicNode familyNode;
  final InfographicNode officeNode;

  const ExpenseForkDiagramCard({
    super.key,
    required this.totalValue,
    required this.familyNode,
    required this.officeNode,
  });

  @override
  Widget build(BuildContext context) {
    final total = (familyNode.amount + officeNode.amount);
    final famPct = total > 0 ? (familyNode.amount / total * 100) : 0.0;
    final offPct = total > 0 ? (officeNode.amount / total * 100) : 0.0;
    final famFlex = total > 0 ? (familyNode.amount * 100 ~/ total).clamp(1, 99) : 50;
    final offFlex = (100 - famFlex).clamp(1, 99);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAFA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFECACA)),
        boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        children: [
          // Top Root Node
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFB91C1C), Color(0xFFEF4444)]),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [BoxShadow(color: const Color(0xFFDC2626).withOpacity(0.28), blurRadius: 8, offset: const Offset(0, 3))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.trending_down_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 7),
                const Text('মোট খরচ', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(14)),
                  child: Text(totalValue, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          // Curved Fork Vector Arrows
          SizedBox(
            height: 38,
            width: double.infinity,
            child: CustomPaint(
              painter: SplitForkArrowPainter(leftColor: familyNode.color, rightColor: officeNode.color),
            ),
          ),
          // Two Branch Cards
          Row(
            children: [
              Expanded(child: _branchCard(familyNode, '${famPct.toStringAsFixed(0)}%')),
              const SizedBox(width: 10),
              Expanded(child: _branchCard(officeNode, '${offPct.toStringAsFixed(0)}%')),
            ],
          ),
          const SizedBox(height: 10),
          // Dual-color proportional ratio bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 7,
              child: Row(
                children: [
                  Expanded(flex: famFlex, child: Container(color: familyNode.color)),
                  const SizedBox(width: 2),
                  Expanded(flex: offFlex, child: Container(color: officeNode.color)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _branchCard(InfographicNode node, String pct) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: node.color.withOpacity(0.35)),
        boxShadow: [BoxShadow(color: node.color.withOpacity(0.08), blurRadius: 5, offset: const Offset(0, 2))],
      ),
      child: Column(
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: node.color,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(node.icon ?? Icons.circle, size: 14, color: node.color),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(node.label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.grey.shade800)),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(node.value, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: node.color)),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                  decoration: BoxDecoration(color: node.color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: Text('মোটের $pct', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: node.color)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 2. PowerPoint Converging Mind-Map — Accounts -> Arrows INTO Total Balance Hub
class BalanceRadialMindMapCard extends StatelessWidget {
  final String totalValue;
  final List<InfographicNode> accounts;

  const BalanceRadialMindMapCard({
    super.key,
    required this.totalValue,
    required this.accounts,
  });

  @override
  Widget build(BuildContext context) {
    final diagramHeight = (accounts.length * 36.0).clamp(124.0, 280.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF0F9FF), Color(0xFFFFFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBAE6FD)),
        boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(color: const Color(0xFF0284C7), borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.hub_rounded, color: Colors.white, size: 13),
                    SizedBox(width: 4),
                    Text('বর্তমান ব্যালেন্স (সব অ্যাকাউন্টের সমন্বয়)', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: diagramHeight,
            width: double.infinity,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Left: Full-width readable Account Pills
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: accounts.map(_accountPill).toList(),
                  ),
                ),
                // Middle: Converging Curved Vector Arrows pointing INTO Total Balance Hub
                SizedBox(
                  width: 38,
                  height: diagramHeight,
                  child: CustomPaint(
                    painter: ConvergingMindMapPainter(
                      colors: accounts.map((a) => a.color).toList(),
                    ),
                  ),
                ),
                // Right: Circular Donut Hub receiving all arrows
                Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [BoxShadow(color: const Color(0xFF0284C7).withOpacity(0.28), blurRadius: 10, spreadRadius: 1)],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [Color(0xFF0369A1), Color(0xFF0EA5E9)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 16),
                        const SizedBox(height: 2),
                        const Text('মোট ব্যালেন্স', style: TextStyle(color: Colors.white70, fontSize: 8.5, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 1),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(totalValue, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountPill(InfographicNode node) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: node.color, width: 3.5),
          right: BorderSide(color: node.color.withOpacity(0.45), width: 1),
          top: BorderSide(color: node.color.withOpacity(0.3), width: 1),
          bottom: BorderSide(color: node.color.withOpacity(0.3), width: 1),
        ),
        boxShadow: [BoxShadow(color: node.color.withOpacity(0.07), blurRadius: 3, offset: const Offset(0, 1.5))],
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              node.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Colors.grey.shade800),
            ),
          ),
          const SizedBox(width: 4),
          Text(node.value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: node.color)),
        ],
      ),
    );
  }
}

/// 3. PowerPoint Chevron Arrow-Ribbon Flow — Total Income -> Sources
class IncomeChevronRibbonCard extends StatelessWidget {
  final String totalValue;
  final double totalAmount;
  final List<InfographicNode> sources;

  const IncomeChevronRibbonCard({
    super.key,
    required this.totalValue,
    required this.totalAmount,
    required this.sources,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFBBF7D0)),
        boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Main PowerPoint Chevron Banner
          Row(
            children: [
              Expanded(
                flex: 6,
                child: ClipPath(
                  clipper: const ChevronBannerClipper(arrowDepth: 16),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 10, 22, 10),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(colors: [Color(0xFF047857), Color(0xFF10B981)]),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.trending_up_rounded, color: Colors.white, size: 18),
                        SizedBox(width: 6),
                        Text('মোট আয়', style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: ClipPath(
                  clipper: const ChevronBannerClipper(arrowDepth: 12, indentLeft: true),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 14, 10),
                    color: const Color(0xFFD1FAE5),
                    alignment: Alignment.center,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(totalValue, style: const TextStyle(color: Color(0xFF065F46), fontSize: 15, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (sources.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFFD1FAE5))),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.info_outline, size: 14, color: Colors.grey),
                  SizedBox(width: 6),
                  Text('এই মাসে কোনো আয় যুক্ত করা হয়নি', style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500)),
                ],
              ),
            )
          else
            ...sources.asMap().entries.map((entry) {
              final idx = entry.key + 1;
              final s = entry.value;
              final pct = totalAmount > 0 ? (s.amount / totalAmount * 100).toStringAsFixed(0) : '0';
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    ClipPath(
                      clipper: const ChevronBannerClipper(arrowDepth: 10),
                      child: Container(
                        width: 44,
                        padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
                        color: s.color,
                        alignment: Alignment.center,
                        child: Text('0$idx', style: const TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: s.color.withOpacity(0.35)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(s.label, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
                            ),
                            Text(s.value, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: s.color)),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(color: s.color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                              child: Text('$pct%', style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: s.color)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

/// 4. PowerPoint Vertical Spine Flowchart — Total Loan & Debt (or Category Breakdown)
class DebtSpineFlowchartCard extends StatelessWidget {
  final String totalValue;
  final double totalAmount;
  final List<InfographicNode> items;
  final String headerTitle;
  final IconData headerIcon;
  final Color headerStartColor;
  final Color headerEndColor;

  const DebtSpineFlowchartCard({
    super.key,
    required this.totalValue,
    required this.totalAmount,
    required this.items,
    this.headerTitle = 'মোট লোন ও দেনা',
    this.headerIcon = Icons.account_balance_rounded,
    this.headerStartColor = const Color(0xFF3B0764),
    this.headerEndColor = const Color(0xFF6D28D9),
  });

  @override
  Widget build(BuildContext context) {
    final headerColor = headerEndColor;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: headerColor.withOpacity(0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: headerColor.withOpacity(0.24)),
        boxShadow: [BoxShadow(color: headerColor.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 3))],
      ),
      child: Column(
        children: [
          // Top Header Banner
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [headerStartColor, headerEndColor]),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(8)),
                  child: Icon(headerIcon, color: Colors.white, size: 17),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(headerTitle, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
                Text(totalValue, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          // Vertical Spine Flowchart Rows
          ...items.asMap().entries.map((entry) {
            final i = entry.key;
            final item = entry.value;
            final ratio = totalAmount > 0 ? (item.amount / totalAmount).clamp(0.0, 1.0) : 0.0;
            final pctText = '${(ratio * 100).toStringAsFixed(0)}%';
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 30,
                    child: CustomPaint(
                      painter: VerticalSpinePainter(
                        spineColor: headerColor,
                        arrowColor: item.color,
                        isFirst: i == 0,
                        isLast: i == items.length - 1,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: item.color.withOpacity(0.35)),
                        boxShadow: [BoxShadow(color: item.color.withOpacity(0.06), blurRadius: 4, offset: const Offset(0, 1.5))],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(item.icon ?? Icons.payments_rounded, size: 15, color: item.color),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(item.label, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Colors.grey.shade800)),
                              ),
                              Text(item.value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: item.color)),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.5),
                                decoration: BoxDecoration(color: item.color.withOpacity(0.12), borderRadius: BorderRadius.circular(8)),
                                child: Text(pctText, style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: item.color)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: ratio,
                              minHeight: 4.5,
                              backgroundColor: item.color.withOpacity(0.12),
                              valueColor: AlwaysStoppedAnimation<Color>(item.color),
                            ),
                          ),
                          if (item.subItems.isNotEmpty) ...[
                            const SizedBox(height: 7),
                            ...item.subItems.asMap().entries.map((subEntry) {
                              final subIdx = subEntry.key;
                              final sub = subEntry.value;
                              return IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    SizedBox(
                                      width: 22,
                                      child: CustomPaint(
                                        painter: VerticalSpinePainter(
                                          spineColor: item.color,
                                          arrowColor: sub.color,
                                          isFirst: subIdx == 0,
                                          isLast: subIdx == item.subItems.length - 1,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Container(
                                        margin: const EdgeInsets.only(top: 4),
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: sub.color.withOpacity(0.05),
                                          borderRadius: BorderRadius.circular(7),
                                          border: Border.all(color: sub.color.withOpacity(0.25)),
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                sub.label,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: Colors.grey.shade800),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(sub.value, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: sub.color)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
