import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../providers/game_state.dart';
import '../../utils/color_utils.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final GameState _gameState = GameState();
  late bool _isDesktop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isDesktop = MediaQuery.of(context).size.width > 600;
  }

  @override
  void initState() {
    super.initState();
    _gameState.addListener(_onStateChanged);
    _gameState.load();
  }

  @override
  void dispose() {
    _gameState.removeListener(_onStateChanged);
    super.dispose();
  }

  void _onStateChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final tokens = _gameState.tokens.entries.toList();
    final totalScore = _gameState.getTotalScore();
    final crossAxisCount = _isDesktop ? 3 : 2;
    final childAspectRatio = _isDesktop ? 1.1 : 0.9;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: _isDesktop ? 250 : 200,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Your Rewards',
                style: GoogleFonts.cinzelDecorative(
                  fontWeight: FontWeight.w600,
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF8A6B3D), Color(0xFF6B4F2D)],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 20,
                      right: 20,
                      child: Icon(
                        Icons.workspace_premium,
                        size: _isDesktop ? 80 : 60,
                        color: faded(Colors.amber, 0.3),
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      left: 20,
                      child: Icon(
                        Icons.auto_stories,
                        size: _isDesktop ? 50 : 40,
                        color: faded(Colors.amber, 0.3),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$totalScore',
                            style: TextStyle(
                              fontSize: _isDesktop ? 64 : 48,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            'Total Score',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: _isDesktop ? 20 : 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.all(_isDesktop ? 24 : 16),
            sliver: tokens.isEmpty
                ? SliverToBoxAdapter(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(_isDesktop ? 60 : 40),
                        child: Column(
                          children: [
                            Icon(
                              Icons.workspace_premium_outlined,
                              size: _isDesktop ? 80 : 64,
                              color: Colors.grey[400],
                            ),
                            SizedBox(height: _isDesktop ? 24 : 16),
                            Text(
                              'No tokens yet!',
                              style: TextStyle(
                                fontSize: _isDesktop ? 24 : 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            SizedBox(height: _isDesktop ? 12 : 8),
                            Text(
                              'Complete chapter quizzes to earn virtue tokens.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.grey,
                                fontSize: _isDesktop ? 18 : 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      crossAxisSpacing: _isDesktop ? 20 : 16,
                      mainAxisSpacing: _isDesktop ? 20 : 16,
                      childAspectRatio: childAspectRatio,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final token = tokens[index];
                        return TokenCard(
                          name: token.key,
                          description: token.value,
                          isDesktop: _isDesktop,
                        );
                      },
                      childCount: tokens.length,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class TokenCard extends StatelessWidget {
  const TokenCard({
    super.key,
    required this.name,
    required this.description,
    required this.isDesktop,
  });

  final String name;
  final String description;
  final bool isDesktop;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.amber.shade50, Colors.orange.shade50],
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: EdgeInsets.all(isDesktop ? 20 : 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.workspace_premium,
                size: isDesktop ? 40 : 32,
                color: Colors.amber.shade700,
              ),
              SizedBox(height: isDesktop ? 16 : 12),
              Text(
                name,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: isDesktop ? 18 : 16,
                ),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: isDesktop ? 12 : 8),
              Text(
                description,
                style: TextStyle(
                  fontSize: isDesktop ? 14 : 12,
                  color: Colors.black54,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
