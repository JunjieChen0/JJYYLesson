import '../models/course_category_catalog.dart';

/// Sorts NJUST courses into seven categories.
class CurriculumProgressService {
  /// Resolves an NJUST course into one of the 7 canonical categories.
  static String resolveCategory({
    required String courseCode,
    required String courseName,
    String courseAttribute = '',
    String courseNature = '',
    CourseCategoryCatalog catalog = CourseCategoryCatalog.empty,
  }) {
    final fromCatalog = catalog.resolveCategory(courseCode: courseCode);
    if (fromCatalog != null && fromCatalog.isNotEmpty) {
      return fromCatalog;
    }

    final text = '$courseName $courseNature $courseAttribute';
    if (RegExp(r'体育|体测|健美操|游泳|篮球|足球|排球|羽毛球|乒乓球|太极|武术|健身').hasMatch(text)) {
      return '体育';
    }
    if (RegExp(r'思想|马克思|毛概|习概|习近平|近代史|史纲|形势与政策|军事|军训|思政|伦理与法治').hasMatch(text)) {
      return '思政';
    }
    if (RegExp(r'英语|大学外语|日语|德语|法语|俄语|韩语|雅思|托福').hasMatch(text)) {
      return '外语';
    }
    if (RegExp(r'实验|实训|实习|课程设计|课设|毕业设计|毕设|金工|电工电子|实践|创新创业实践').hasMatch(text)) {
      return '实验实践';
    }
    if (RegExp(r'高等数学|高数|数学分析|线性代数|概率论|数理统计|复变函数|积分变换|计算方法|大学物理|普通物理|离散数学')
        .hasMatch(text)) {
      return '数理基础';
    }
    if (RegExp(r'通识|公选|任意选修|任选|审美|艺术|音乐|心理|文学|鉴赏|博雅').hasMatch(text)) {
      return '通识素质';
    }
    return '专业课';
  }
}
