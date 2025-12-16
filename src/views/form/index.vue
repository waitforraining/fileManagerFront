<template>
    
<div class="minio-file-manager">
    <div v-if="loading" class="loading-state" style="padding: 50px; text-align: center;" v-loading="loading" element-loading-text="加载中..." element-loading-spinner="el-icon-loading">
    </div>
    <!-- 原有：文件列表核心区域 -->
    <div class="file-manager-content">
        <!-- 加载状态 -->
        
        <!-- 1. 桶列表（currentBucket 为空时展示） -->
        <el-table 
        v-if="currentBucket === ''" 
        :data="minIOData.buckets" 
        border 
        size="mini" 
        :header-cell-style="{ background: '#f5f7fa' }"
        >
        <el-table-column prop="bucketName" label="桶名称" min-width="200">
            <template slot-scope="scope">
            <el-icon class="folder-icon" style="color: #409eff;">
                <Folder />
            </el-icon>
            <span 
                class="bucket-name" 
                @click="handleBucketClick(scope.row.bucketName)" 
                style="cursor: pointer; margin-left: 5px;"
            >
                {{ scope.row.bucketName }}
            </span>
            </template>
        </el-table-column>
        <el-table-column prop="creationDate" label="创建时间" width="200" />
        </el-table>
        <!-- 文件列表（核心） -->
        <el-table v-else :data= "getTableData()" border size="mini" :header-cell-style="{ background: '#f5f7fa' }">
            <el-table-column prop="name" label="名称" min-width="200">
                <template slot-scope="scope">
                    <!-- 文件夹/文件图标区分 -->
                    <el-icon v-if="scope.row.is_dir" class="file-icon folder" style="color: #409eff;">
                        <el-icon-folder />
                    </el-icon>
                    <el-icon v-else class="file-icon file" style="color: #666; cursor: pointer;" @click.native.stop="handleFileClick(scope.row)">
                        <el-icon-document />
                    </el-icon>
                    <!-- 核心：文件夹点击进入，文件点击预览 -->
                    <span class="file-name" @click="scope.row.is_dir ? handleFolderClick(scope.row) : handleFileClick(scope.row)" :style="{ cursor: scope.row.is_dir ? 'pointer' : 'pointer' }">
                        {{ scope.row.object_name}}
                    </span>
                </template>
            </el-table-column>
            <el-table-column prop="size" label="大小" width="120">
                <template slot-scope="scope">
                    <span v-if="scope.row.is_dir">-</span>
                    <span v-else>{{ formatFileSize(scope.row.size) }}</span>
                </template>
            </el-table-column>
            <el-table-column prop="updateTime" label="修改时间" width="200" >
                <template slot-scope="scope">
                    <span v-if="scope.row.is_dir">-</span>
                    <span v-else>{{ scope.row.last_modified }}</span>
                </template>
            </el-table-column>
        </el-table>
    </div>

    <!-- 文件预览侧边栏 -->
    <div class="file-preview-sidebar" :class="{ 'active': showPreview }">
        <FileVisual 
            :selected-file="selectedFile" 
            :current-bucket="currentBucket"
            @close="closePreview"
            @enter-folder="handleFolderClick"
        />
    </div>
</div>
</template>

<script>
import 'element-ui/lib/theme-chalk/index.css'

import axios from 'axios'
import {
  ElEmpty, // 组件：需注册
  ElLoading, // 方法：无需注册
  ElMessage, // 方法：无需注册
  ElMenu, // 组件：需注册
  ElMenuItem, // 组件：需注册
  ElSubmenu // 组件：需注册
} from 'element-ui'
import FileVisual from '@/components/FileVisual/index.vue'

export default {
    
    name: 'MinioFileManager',

    props: {
    // 通过 props 接收路由参数（替代直接读取 $route），更符合组件化
        bucket: {
        type: String,
        default: ''
    },
    folderPath: {
      type: [Array, String, undefined],
      default: () => []
    }
  },
    components: {
        ElEmpty,
        ElMenu,
        ElMenuItem,
        ElSubmenu,
        FileVisual,
    },
    
    data() {
        return {
            // 核心：存储桶
            currentBucket: '',
            // 核心：路径相关（适配MinIO的prefix）
            currentPath: '/', // 前端展示路径
            prefix: '', // 传给后端的prefix参数
            pathList: [], // 面包屑列表
            // 核心：文件列表数据
            fileList: [],
            // 核心：分页参数
            total: 0,
            loading: false,
            bucketList: [], // 声明为普通数组
            // 文件预览相关
            showPreview: false,
            selectedFile: null,
            // 模拟测试数据（完全模拟后端返回格式）
            minIOData: {
                buckets: [],
                data:   {}
            },
            mockData: {
                // 根目录数据（prefix=''）
                '': {
                    items: [{
                            object_name: '文档资料/',
                            is_dir: true,
                            size: 0,
                            last_modified: '2025-12-05 10:20:30'
                        },
                        {
                            object_name: '产品图片.png',
                            is_dir: false,
                            size: 204800,
                            last_modified: '2025-12-04 15:30:20'
                        },
                        {
                            object_name: '接口文档.pdf',
                            is_dir: false,
                            size: 1048576,
                            last_modified: '2025-12-03 09:15:10'
                        },
                        {
                            object_name: '临时文件/',
                            is_dir: true,
                            size: 0,
                            last_modified: '2025-12-02 16:40:00'
                        },
                        {
                            object_name: '开发手册.docx',
                            is_dir: false,
                            size: 524288,
                            last_modified: '2025-12-01 11:25:00'
                        },
                        {
                            object_name: '设计图/',
                            is_dir: true,
                            size: 0,
                            last_modified: '2025-11-30 14:10:00'
                        }
                    ],
                    pagination: {
                        next_marker: null,
                        count: 6
                    }
                },
                // 文档资料子目录（prefix='文档资料/'）
                '文档资料/': {
                    items: [{
                            object_name: '文档资料/需求文档/',
                            is_dir: true,
                            size: 0,
                            last_modified: '2025-12-05 11:20:30'
                        },
                        {
                            object_name: '文档资料/技术方案.docx',
                            is_dir: false,
                            size: 838860,
                            last_modified: '2025-12-05 10:30:30'
                        },
                        {
                            object_name: '文档资料/会议纪要.txt',
                            is_dir: false,
                            size: 10240,
                            last_modified: '2025-12-05 09:40:30'
                        }
                    ],
                    pagination: {
                        next_marker: null,
                        count: 3
                    }
                },
                // 临时文件子目录（prefix='临时文件/'）
                '临时文件/': {
                    items: [{
                            object_name: '临时文件/测试数据.xlsx',
                            is_dir: false,
                            size: 153600,
                            last_modified: '2025-12-02 17:00:00'
                        },
                        {
                            object_name: '临时文件/草稿/',
                            is_dir: true,
                            size: 0,
                            last_modified: '2025-12-02 16:50:00'
                        }
                    ],
                    pagination: {
                        next_marker: null,
                        count: 2
                    }
                },
                // 设计图子目录（prefix='设计图/'）
                '设计图/': {
                    items: [{
                            object_name: '设计图/首页原型.png',
                            is_dir: false,
                            size: 307200,
                            last_modified: '2025-11-30 14:20:00'
                        },
                        {
                            object_name: '设计图/详情页.psd',
                            is_dir: false,
                            size: 2097152,
                            last_modified: '2025-11-30 14:15:00'
                        }
                    ],
                    pagination: {
                        next_marker: null,
                        count: 2
                    }
                },
                // 需求文档子目录（prefix='文档资料/需求文档/'）
                '文档资料/需求文档/': {
                    items: [{
                            object_name: '文档资料/需求文档/v1.0.docx',
                            is_dir: false,
                            size: 614400,
                            last_modified: '2025-12-05 11:30:30'
                        },
                        {
                            object_name: '文档资料/需求文档/v2.0.docx',
                            is_dir: false,
                            size: 720896,
                            last_modified: '2025-12-05 11:40:30'
                        }
                    ],
                    pagination: {
                        next_marker: null,
                        count: 2
                    }
                },
                // 草稿子目录（prefix='临时文件/草稿/'）
                '临时文件/草稿/': {
                    items: [],
                    pagination: {
                        next_marker: null,
                        count: 0
                    }
                }
            }
        }
    },

    watch: {
    },
    created() {
        this.handleRouteParams()
    },
    methods: {

        getTableData() {
            // 1. 定义目标路径
            const targetKey = `${this.currentBucket}/${this.prefix}`;
            // 2. 逐层安全访问，每一层都做空值校验（Vue 2 无可选链，用 && 兜底）
            const dataLayer = this.minIOData && this.minIOData.data ? this.minIOData.data : {};
            const targetData = dataLayer[targetKey] ? dataLayer[targetKey] : {};
            const items = targetData.items ? targetData.items : [];
            // 3. 确保返回的是数组（避免非数组导致表格渲染异常）
            return Array.isArray(items) ? items : [];
        },
        handleRouteParams() {
            // 场景1：无bucket参数 → 加载所有存储桶
            if (!this.bucket || this.bucket.trim() === '') {
                this.currentBucket = '';
                this.prefix = '';
                this.fetchAllBuckets();
                return;
            }

            // 场景2：有bucket参数 → 初始化文件列表
            this.currentBucket = this.bucket.trim();
            
            // 处理文件夹路径：多级路径数组拼接为字符串（如 ['a', 'b'] → 'a/b/'）
            if (this.folderPath.length > 0) {
            // 过滤空路径段，避免多余的 /
                const validPaths = this.folderPath.filter(item => item.trim() !== '');
                this.prefix = `${validPaths.join('/')}/`;
            } else {
            // 无文件夹路径 → 存储桶根目录
                this.prefix = '';
            }

            // 加载文件列表
            this.fetchFileList();
        },
        async fetchFileList() {
            this.loading = true
            try {
                // 模拟接口请求延迟
                await new Promise(resolve => setTimeout(resolve, 500))
                const response = await axios.get('http://localhost:8000/api/files/list/page', {
                timeout: 10000,  // 原有超时配置
                params: {        // 添加查询参数
                    bucket_name: this.currentBucket,
                    prefix: this.prefix,
                    recursive: false,
                }
                });
                // 校验后端返回格式
                if (response.data.code !== 200) {
                    throw new Error(response.data.msg || '获取桶列表失败')
                }
                console.log('获取文件列表成功：', response.data)
                // 处理后端返回的桶数据（结构：[{bucket_name: 'xxx', creation_date: 'xxx'}, ...]）
                this.minIOData['data'][this.currentBucket + '/' + this.prefix] = response.data.data
                console.log('存储的文件列表数据：', this.minIOData['data'][this.currentBucket + '/' + this.prefix])

                // 从模拟数据中获取对应prefix的内容
                // const mockRes = this.mockData[this.prefix] || {
                //     items: [],
                //     pagination: {
                //         next_marker: null,
                //         count: 0
                //     }
                // }
                
                // // 转换测试数据为前端格式
                // this.fileList = mockRes.items.map(item => ({
                //     name: this.getDisplayName(item.object_name),
                //     type: item.is_dir ? 'folder' : 'file',
                //     size: item.size,
                //     updateTime: item.last_modified,
                //     path: item.object_name // 保留MinIO的object_name用于跳转
                // }))

            } catch (error) {
                console.error('加载失败：', error)
                ElMessage.error('加载文件列表失败，请重试')
            } finally {
                this.loading = false
            }
        },
        // 获取所有桶的请求方法
        async fetchAllBuckets() {
            this.loading = true
            try {
                // 调用后端 /api/buckets 接口
                const response = await axios.get('http://localhost:8000/api/buckets', { timeout: 10000 })

                // 校验后端返回格式
                if (response.data.code !== 200) {
                    throw new Error(response.data.msg || '获取桶列表失败')
                }

                // 处理后端返回的桶数据（结构：[{bucket_name: 'xxx', creation_date: 'xxx'}, ...]）
                this.minIOData['buckets'] = response.data.data.map(bucket => ({
                    bucketName: bucket.bucket_name, // 前端统一命名（驼峰）
                    creationDate: bucket.creation_date, // 创建时间

                }))
                console.log('获取桶列表成功：', this.minIOData['buckets'])
                console.log(`设置 prefix 为: ${this.prefix}`)

            } catch (error) {
                console.error('获取桶列表失败：', error)
                this.bucketList.value = [] // 异常时清空列表
            } finally {
                this.loading = false
            }
        },


        handleBucketClick(bucketName) {
            this.$router.push({
                name: 'FileManagerRoot',
                params: {
                    bucket:bucketName,
                }
            })
        },
        /**
         * 核心：文件夹点击进入子目录
         */

        
        handleFolderClick(folder) {

            // 1. 补充 bucket（从当前页面的 currentBucket 取，因为数据里没有）
            const bucket = this.currentBucket;
            // 3. 处理 path：folder.path 是 object_name（如 '文档资料/'），去掉末尾的 / 方便拆分
            const rawPath = folder.object_name || '';
            const path = rawPath.endsWith('/') ? rawPath.slice(0, -1) : rawPath;

            // 4. 打印解构后的参数，确认是否正确
            console.log('🔑 跳转参数解析：', {
                bucket: bucket,
                path: path,
                pathArr: path.split('/').filter(Boolean) // 拆分多级路径
            });

            if (!path) {
                this.$router.push({
                    name: 'FileManagerRoot',
                    params: {
                        bucket
                    }
                });
            } else {
                const folderPath = path.split('/').filter(Boolean);
                this.$router.push({
                    name: 'FileManager',
                    params: {
                        bucket,
                        folderPath
                    }
                });

                // 同步更新 prefix（MinIO 路径），加载对应文件夹数据
                //this.prefix = folder.path; // folder.path 是带 / 的（如 '文档资料/'），直接赋值给 prefix
                this.pageMarker = null;
                //this.fetchFileList(); // 重新加载子文件夹数据
            }
        },

        /**
         * 核心：分页切换（模拟分页逻辑）
         */
        handlePageChange(page) {
            this.pageMarker = page === 1 ? null : this.nextMarker
            //this.fetchFileList()
        },

        /**
         * 辅助：获取文件/文件夹展示名称（去掉前缀）
         */
        getDisplayName(objectName) {
            if (objectName.endsWith('/')) {
                return objectName.split('/').filter(Boolean).pop() || '/'
            }
            return objectName.split('/').pop() || objectName
        },

        /**
         * 辅助：格式化文件大小
         */
        formatFileSize(size) {
            if (size === 0) return '0 B'
            const units = ['B', 'KB', 'MB', 'GB']
            let index = 0
            let formattedSize = size
            while (formattedSize >= 1024 && index < units.length - 1) {
                formattedSize /= 1024
                index++
            }
            return `${formattedSize.toFixed(2)} ${units[index]}`
        },

        // 文件预览相关方法
        handleFileClick(file) {
            if (file.is_dir) return;
            
            this.selectedFile = file;
            this.showPreview = true;
        },

        closePreview() {
            this.showPreview = false;
            this.selectedFile = null;
        }
    }
}
</script>

<style scoped>
.minio-file-manager {
    padding: 0;
    display: flex;
    flex-direction: column;
    height: 100vh;
    overflow: hidden;
    background: #13141f;
    color: #fff;
}

.file-manager-content {
    flex: 1;
    min-height: 0;
    padding: 20px;
    overflow: hidden;
    background: #13141f;
}

.file-manager-header {
    margin-bottom: 20px;
}

.file-name:hover {
    color: #f67412;
    text-decoration: underline;
}

.pagination {
    margin-top: 15px;
}

/* MinIO 深色主题样式 */
.el-table {
    background: #1a1b2e;
    border: 1px solid #2d2e44;
}

.el-table th, .el-table td {
    border-bottom: 1px solid #2d2e44;
    color: #fff;
}

.el-table th {
    background: #1f2130 !important;
    color: #9ca3af;
}

.el-table tr {
    background: #1a1b2e;
}

.el-table tr:hover > td {
    background: #25263b !important;
}

/* 自定义表格边框 */
.el-table--border, .el-table--group {
    border: 1px solid #2d2e44;
}

.el-table--border::after, .el-table--group::after, .el-table::before {
    background-color: #2d2e44;
}

/* MinIO 橙色主题 */
.bucket-name:hover {
    color: #f67412;
}

.folder-icon {
    color: #f67412;
}

/* 文件图标 */
.file-icon.folder {
    color: #f67412;
}

.file-icon.file {
    color: #6b7280;
}

.file-icon.file:hover {
    color: #f67412;
}

/* 文件预览侧边栏样式 */
.file-preview-sidebar {
    height: 0;
    background: #fff;
    border: 1px solid #e4e7ed;
    border-radius: 4px;
    overflow: hidden;
    transition: height 0.3s ease;
    display: flex;
    flex-direction: column;
    border-top: 1px solid #e4e7ed;
}

.file-preview-sidebar.active {
    height: 50vh;
    min-height: 400px;
    max-height: 70vh;
}

.preview-header {
    padding: 15px 20px;
    border-bottom: 1px solid #e4e7ed;
    display: flex;
    justify-content: space-between;
    align-items: center;
    background: #f5f7fa;
}

.preview-header h3 {
    margin: 0;
    font-size: 16px;
    color: #303133;
}

.preview-content {
    flex: 1;
    padding: 20px;
    overflow-y: auto;
}

.file-info {
    margin-bottom: 20px;
    padding-bottom: 15px;
    border-bottom: 1px solid #e4e7ed;
}

.file-name {
    font-size: 16px;
    font-weight: bold;
    color: #303133;
    margin-bottom: 8px;
    word-break: break-all;
}

.file-meta {
    display: flex;
    flex-direction: column;
    gap: 4px;
    font-size: 12px;
    color: #909399;
}

.preview-body {
    min-height: 300px;
}

.image-preview img {
    max-width: 100%;
    max-height: 400px;
    border-radius: 4px;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
}

.text-preview {
    width: 100%;
}

.pdf-preview iframe {
    border: none;
    border-radius: 4px;
}

.no-preview, .no-file-selected {
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    height: 200px;
    color: #909399;
}

.no-preview p, .no-file-selected p {
    margin: 15px 0 20px 0;
    font-size: 14px;
}

.no-preview-icon {
    margin-bottom: 10px;
}

/* 响应式设计 */
@media (max-width: 768px) {
    .file-preview-sidebar.active {
        height: 60vh;
        min-height: 300px;
    }
    
    .minio-file-manager {
        padding: 0;
    }
    
    .file-manager-content {
        padding: 5px;
    }
}
</style>
