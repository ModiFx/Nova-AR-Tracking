import 'package:flutter/material.dart';
import '../../core/models/exercise_type.dart';
import '../../core/models/pose_result.dart';
import '../../core/models/feedback_result.dart';
import '../../core/models/exercise_session.dart';

class SessionScreen extends StatefulWidget {
  final ExerciseType exerciseType;
  final List<PoseResult> poseHistory;
  final List<FeedbackResult> feedbackHistory;
  
  const SessionScreen({
    super.key,
    required this.exerciseType,
    required this.poseHistory,
    required this.feedbackHistory,
  });

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }
  
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.exerciseType.displayName} Session'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Summary'),
            Tab(text: 'Timeline'),
            Tab(text: 'Tips'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSummaryTab(),
          _buildTimelineTab(),
          _buildTipsTab(),
        ],
      ),
    );
  }
  
  Widget _buildSummaryTab() {
    final sessionStats = _calculateSessionStats();
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Session overview
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Session Overview',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Duration',
                          '${sessionStats['duration']} min',
                          Icons.timer,
                          Colors.blue,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildStatCard(
                          'Poses Analyzed',
                          '${sessionStats['pose_count']}',
                          Icons.visibility,
                          Colors.green,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Overall Score',
                          '${sessionStats['overall_score']}%',
                          Icons.star,
                          _getScoreColor(sessionStats['overall_score']),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildStatCard(
                          'Feedbacks',
                          '${sessionStats['feedback_count']}',
                          Icons.feedback,
                          Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Fault breakdown
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Form Analysis',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  _buildFaultBreakdown(sessionStats['fault_breakdown']),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Improvement areas
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Areas for Improvement',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  ..._buildImprovementAreas(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildTimelineTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: widget.poseHistory.length,
      itemBuilder: (context, index) {
        final pose = widget.poseHistory[index];
        final timestamp = pose.timestamp;
        final feedbacks = widget.feedbackHistory
            .where((f) => f.timestamp.difference(timestamp).abs().inSeconds < 5)
            .toList();
        
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: feedbacks.isEmpty ? Colors.green : Colors.orange,
              child: Icon(
                feedbacks.isEmpty ? Icons.check : Icons.warning,
                color: Colors.white,
              ),
            ),
            title: Text(
              'Pose ${index + 1}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Confidence: ${(pose.confidence * 100).toStringAsFixed(1)}%'),
                if (feedbacks.isNotEmpty)
                  ...feedbacks.map((feedback) => Text(
                    '• ${feedback.faultType.displayName}',
                    style: TextStyle(color: _getSeverityColor(feedback.severity)),
                  )),
              ],
            ),
            trailing: Text(
              '${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}:${timestamp.second.toString().padLeft(2, '0')}',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildTipsTab() {
    final uniqueFeedbacks = widget.feedbackHistory
        .fold<Map<FaultType, FeedbackResult>>({}, (map, feedback) {
      if (!map.containsKey(feedback.faultType) || 
          feedback.confidence > map[feedback.faultType]!.confidence) {
        map[feedback.faultType] = feedback;
      }
      return map;
    });
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: uniqueFeedbacks.length,
      itemBuilder: (context, index) {
        final feedback = uniqueFeedbacks.values.elementAt(index);
        
        return Card(
          margin: const EdgeInsets.only(bottom: 16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getSeverityColor(feedback.severity),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        feedback.severity.displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feedback.faultType.displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  feedback.faultType.description,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Corrective Tips:',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                ...feedback.correctiveTips.map((tip) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('• '),
                      Expanded(child: Text(tip)),
                    ],
                  ),
                )),
              ],
            ),
          ),
        );
      },
    );
  }
  
  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color.withOpacity(0.7),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildFaultBreakdown(Map<String, int> faultBreakdown) {
    return Column(
      children: [
        _buildFaultRow('Critical', faultBreakdown['critical'] ?? 0, Colors.red),
        _buildFaultRow('Major', faultBreakdown['major'] ?? 0, Colors.orange),
        _buildFaultRow('Minor', faultBreakdown['minor'] ?? 0, Colors.yellow),
      ],
    );
  }
  
  Widget _buildFaultRow(String label, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(label),
          const Spacer(),
          Text(
            count.toString(),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
  
  List<Widget> _buildImprovementAreas() {
    final uniqueFeedbacks = widget.feedbackHistory
        .fold<Map<FaultType, FeedbackResult>>({}, (map, feedback) {
      if (!map.containsKey(feedback.faultType) || 
          feedback.confidence > map[feedback.faultType]!.confidence) {
        map[feedback.faultType] = feedback;
      }
      return map;
    });
    
    // Sort by severity and confidence
    final sortedFeedbacks = uniqueFeedbacks.values.toList()
      ..sort((a, b) {
        if (a.severity != b.severity) {
          return b.severity.value.compareTo(a.severity.value);
        }
        return b.confidence.compareTo(a.confidence);
      });
    
    return sortedFeedbacks.take(3).map((feedback) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _getSeverityColor(feedback.severity),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                feedback.severity.displayName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(feedback.faultType.displayName),
            ),
          ],
        ),
      );
    }).toList();
  }
  
  Map<String, dynamic> _calculateSessionStats() {
    final duration = widget.poseHistory.isNotEmpty
        ? widget.poseHistory.last.timestamp
            .difference(widget.poseHistory.first.timestamp)
            .inMinutes
        : 0;
    
    final faultBreakdown = <String, int>{
      'critical': 0,
      'major': 0,
      'minor': 0,
    };
    
    for (final feedback in widget.feedbackHistory) {
      switch (feedback.severity) {
        case SeverityLevel.critical:
          faultBreakdown['critical'] = (faultBreakdown['critical'] ?? 0) + 1;
          break;
        case SeverityLevel.major:
          faultBreakdown['major'] = (faultBreakdown['major'] ?? 0) + 1;
          break;
        case SeverityLevel.minor:
          faultBreakdown['minor'] = (faultBreakdown['minor'] ?? 0) + 1;
          break;
      }
    }
    
    final totalFaults = faultBreakdown.values.reduce((a, b) => a + b);
    final overallScore = widget.poseHistory.isNotEmpty
        ? (100 - (totalFaults * 10)).clamp(0, 100)
        : 100;
    
    return {
      'duration': duration,
      'pose_count': widget.poseHistory.length,
      'overall_score': overallScore,
      'feedback_count': widget.feedbackHistory.length,
      'fault_breakdown': faultBreakdown,
    };
  }
  
  Color _getScoreColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }
  
  Color _getSeverityColor(SeverityLevel severity) {
    switch (severity) {
      case SeverityLevel.critical:
        return Colors.red;
      case SeverityLevel.major:
        return Colors.orange;
      case SeverityLevel.minor:
        return Colors.yellow;
    }
  }
}