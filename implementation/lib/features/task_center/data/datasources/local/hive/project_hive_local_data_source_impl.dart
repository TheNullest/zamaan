import 'package:zamaan/features/task_center/data/datasources/local/bases/project_local_data_source.dart';
import 'package:zamaan/features/task_center/data/models/local/project_hive_model.dart';
import 'package:zamaan/shared/data/datasources/local/base_hive_local_data_source_impl.dart';

class ProjectHiveLocalDataSourceImpl extends BaseHiveLocalDataSourceImpl<ProjectHiveModel>
    implements ProjectLocalDataSource<ProjectHiveModel> {
  ProjectHiveLocalDataSourceImpl({required super.box});
}
