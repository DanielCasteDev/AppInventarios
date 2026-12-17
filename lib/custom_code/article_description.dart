import 'package:flutter/material.dart';
import '/flutter_flow/flutter_flow_theme.dart';

String additionalArticleDescription(dynamic article) {
  if (article is! Map) return '';
  for (final entry in article.entries) {
    if (entry.key.toString().toLowerCase() == 'u_appdesc2') {
      return entry.value?.toString().trim() ?? '';
    }
  }
  return '';
}

class ArticleDescription extends StatelessWidget {
  const ArticleDescription(this.article, {super.key});
  final dynamic article;

  @override
  Widget build(BuildContext context) {
    final description = additionalArticleDescription(article);
    if (description.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Text(description,
          softWrap: true,
          style: FlutterFlowTheme.of(context).bodySmall.copyWith(
              color: FlutterFlowTheme.of(context).secondaryText, height: 1.4)),
    );
  }
}
