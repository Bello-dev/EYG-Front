import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

String trainingModuleTypeLabel(String type) {
  switch (type) {
    case 'VIDEO_MP4':
      return tr('training.module_type_video');
    case 'AUDIO_MP3':
      return tr('training.module_type_audio');
    case 'PDF_DOC':
      return tr('training.module_type_pdf');
    case 'TEXT_ARTICLE':
      return tr('training.module_type_text');
    default:
      return type;
  }
}

IconData trainingModuleTypeIcon(String type) {
  switch (type) {
    case 'VIDEO_MP4':
      return Icons.play_circle_outline_rounded;
    case 'AUDIO_MP3':
      return Icons.graphic_eq_rounded;
    case 'PDF_DOC':
      return Icons.picture_as_pdf_outlined;
    case 'TEXT_ARTICLE':
      return Icons.article_outlined;
    default:
      return Icons.menu_book_outlined;
  }
}
