<template>
  <div class="file-preview-panel">
    <div class="preview-header">
      <div class="header-left">
        <el-icon class="file-icon" :style="{ color: getFileIconColor() }">
          <el-icon-folder v-if="selectedFile && selectedFile.is_dir" />
          <el-icon-document v-else />
        </el-icon>
        <span class="file-name" v-if="selectedFile">{{ selectedFile.object_name }}</span>
      </div>
      <el-button type="text" icon="el-icon-close" @click="closePreview" class="close-btn"></el-button>
    </div>
    
    <div class="preview-content" v-if="selectedFile">
      <!-- 文件信息区域 -->
      <div class="file-info-section">
        <div class="info-row">
          <span class="info-label">文件类型：</span>
          <span class="info-value">{{ getFileType(selectedFile.object_name) }}</span>
        </div>
        <div class="info-row" v-if="!selectedFile.is_dir">
          <span class="info-label">文件大小：</span>
          <span class="info-value">{{ formatFileSize(selectedFile.size) }}</span>
        </div>
        <div class="info-row">
          <span class="info-label">修改时间：</span>
          <span class="info-value">{{ selectedFile.last_modified }}</span>
        </div>
      </div>
      
      <!-- 预览区域 -->
      <div class="preview-body">
        <!-- 如果是文件夹 -->
        <div v-if="selectedFile.is_dir" class="folder-preview">
          <el-icon class="folder-large-icon">
            <el-icon-folder />
          </el-icon>
          <p>这是一个文件夹</p>
          <el-button type="primary" size="small" @click="enterFolder">进入文件夹</el-button>
        </div>
        
        <!-- 图片预览 -->
        <div v-else-if="isImageFile(selectedFile.object_name)" class="image-preview">
          <div class="image-container">
            <img 
              :src="imageUrl" 
              alt="图片预览" 
              @error="handleImageError"
              @load="handleImageLoad"
              v-show="!imageLoading"
            />
            <div v-if="imageLoading" class="image-loading">
              <el-icon class="is-loading">
                <el-icon-loading />
              </el-icon>
              <p>加载中...</p>
            </div>
          </div>
          <div class="image-actions">
            <el-button size="small" @click="downloadFile(selectedFile)">
              <i class="el-icon-download"></i> 下载
            </el-button>
            <el-button size="small" @click="openInNewTab(selectedFile)">
              <i class="el-icon-view"></i> 新窗口打开
            </el-button>
          </div>
        </div>
        
        <!-- 文本预览 -->
        <div v-else-if="isTextFile(selectedFile.object_name)" class="text-preview">
          <div class="text-toolbar">
            <span class="text-info">文本预览</span>
            <div class="text-actions">
              <el-button size="mini" @click="downloadFile(selectedFile)">
                <i class="el-icon-download"></i> 下载
              </el-button>
            </div>
          </div>
          <div class="text-content">
            <el-input
              type="textarea"
              :rows="15"
              v-model="fileTextContent"
              readonly
              :placeholder="textLoading ? '加载中...' : '文件内容为空或加载失败'"
            />
          </div>
        </div>
        
        <!-- PDF预览 -->
        <div v-else-if="isPdfFile(selectedFile.object_name)" class="pdf-preview">
          <div class="pdf-toolbar">
            <div class="pdf-info-section">
              <span class="pdf-info">PDF预览</span>
              <span v-if="pdfTotalPages > 0" class="pdf-pages">
                第 {{ pdfCurrentPage }} / {{ pdfTotalPages }} 页
              </span>
            </div>
            <div class="pdf-actions">
              <el-button-group size="mini">
                <el-button @click="zoomOut" :disabled="pdfZoom <= 25">
                  <i class="el-icon-zoom-out"></i>
                </el-button>
                <el-button @click="resetZoom">
                  {{ pdfZoom }}%
                </el-button>
                <el-button @click="zoomIn" :disabled="pdfZoom >= 200">
                  <i class="el-icon-zoom-in"></i>
                </el-button>
              </el-button-group>
              <el-button-group size="mini" class="pdf-navigation">
                <el-button @click="previousPage" :disabled="pdfCurrentPage <= 1">
                  <i class="el-icon-arrow-left"></i> 上一页
                </el-button>
                <el-button @click="nextPage" :disabled="pdfCurrentPage >= pdfTotalPages">
                  下一页 <i class="el-icon-arrow-right"></i>
                </el-button>
              </el-button-group>
              <el-button size="mini" @click="toggleViewerType">
                <i :class="pdfViewerType === 'iframe' ? 'el-icon-document' : 'el-icon-picture-outline'"></i> 
                {{ pdfViewerType === 'iframe' ? '嵌入模式' : '框架模式' }}
              </el-button>
              <el-button size="mini" @click="downloadFile(selectedFile)">
                <i class="el-icon-download"></i> 下载
              </el-button>
              <el-button size="mini" @click="openInNewTab(selectedFile)">
                <i class="el-icon-view"></i> 新窗口打开
              </el-button>
            </div>
          </div>
          
          <div class="pdf-container" :class="{ 'loading': pdfLoading, 'error': pdfError }">
            <!-- 加载状态 -->
            <div v-if="pdfLoading" class="pdf-loading">
              <el-icon class="is-loading">
                <el-icon-loading />
              </el-icon>
              <p>PDF 加载中...</p>
            </div>
            
            <!-- 错误状态 -->
            <div v-else-if="pdfError" class="pdf-error">
              <el-icon class="error-icon">
                <el-icon-warning />
              </el-icon>
              <p>PDF 加载失败</p>
              <el-button type="primary" size="small" @click="retryPdfLoad">重试</el-button>
            </div>
            
            <!-- iframe 模式 -->
            <iframe
              v-else-if="pdfViewerType === 'iframe'"
              :src="pdfUrl"
              width="100%"
              height="500px"
              frameborder="0"
              @load="handlePdfLoad"
              @error="handlePdfError"
            ></iframe>
            
            <!-- embed 模式 -->
            <embed
              v-else
              :src="pdfUrl"
              type="application/pdf"
              width="100%"
              height="500px"
              @load="handlePdfLoad"
              @error="handlePdfError"
              class="pdf-embed"
            />
          </div>
          
          <!-- PDF 缩略图导航 -->
          <div v-if="pdfTotalPages > 1" class="pdf-thumbnails">
            <div class="thumbnails-header">
              <span>页面缩略图</span>
              <el-button size="mini" @click="toggleThumbnails">
                <i class="el-icon-arrow-up" v-if="showThumbnails"></i>
                <i class="el-icon-arrow-down" v-else></i>
              </el-button>
            </div>
            <div v-show="showThumbnails" class="thumbnails-container">
              <div 
                v-for="page in Math.min(pdfTotalPages, 10)" 
                :key="page"
                class="thumbnail-item"
                :class="{ active: page === pdfCurrentPage }"
                @click="goToPage(page)"
              >
                <div class="thumbnail-page">
                  <el-icon>
                    <el-icon-document />
                  </el-icon>
                  <span>{{ page }}</span>
                </div>
              </div>
            </div>
          </div>
        </div>
        
        <!-- Excel预览 -->
        <div v-else-if="isExcelFile(selectedFile.object_name)" class="excel-preview">
          <div class="excel-info">
            <el-icon class="excel-icon">
              <el-icon-s-grid />
            </el-icon>
            <p>Excel 文件</p>
            <p class="excel-hint">点击下载按钮查看完整内容</p>
          </div>
          <div class="excel-actions">
            <el-button type="primary" @click="downloadFile(selectedFile)">
              <i class="el-icon-download"></i> 下载文件
            </el-button>
          </div>
        </div>
        
        <!-- 其他文件类型 -->
        <div v-else class="no-preview">
          <el-icon class="no-preview-icon">
            <el-icon-document />
          </el-icon>
          <div class="no-preview-info">
            <p>此文件类型暂不支持预览</p>
            <p class="file-hint">{{ selectedFile.object_name }}</p>
          </div>
          <el-button type="primary" @click="downloadFile(selectedFile)">
            <i class="el-icon-download"></i> 下载文件
          </el-button>
        </div>
      </div>
    </div>
    
    <!-- 未选择文件时的提示 -->
    <div v-else class="no-file-selected">
      <el-icon class="no-file-icon">
        <el-icon-document />
      </el-icon>
      <p>请选择一个文件进行预览</p>
      <p class="hint">点击文件列表中的文件即可预览</p>
    </div>
  </div>
</template>

<script>
import axios from 'axios'

export default {
  name: 'FilePreview',
  props: {
    selectedFile: {
      type: Object,
      default: null
    },
    currentBucket: {
      type: String,
      default: ''
    }
  },
  data() {
    return {
      fileTextContent: '',
      textLoading: false,
      imageLoading: false,
      pdfLoading: false,
      pdfError: false,
      pdfZoom: 100,
      pdfCurrentPage: 1,
      pdfTotalPages: 0,
      pdfViewerType: 'iframe', // 'iframe' 或 'embed'
      showThumbnails: false,
      pdfUrl: '', // 存储 PDF URL
      imageUrl: '' // 存储图片 URL
    }
  },
  watch: {
    selectedFile: {
      async handler(newFile) {
        if (newFile && !newFile.is_dir && this.isTextFile(newFile.object_name)) {
          this.loadTextFileContent(newFile)
        } else {
          this.fileTextContent = ''
        }
        
        if (newFile && this.isImageFile(newFile.object_name)) {
          this.imageLoading = true
          await this.loadImageUrl(newFile)
        } else {
          this.imageUrl = ''
        }
        
        // PDF 初始化
        if (newFile && this.isPdfFile(newFile.object_name)) {
          await this.initPdfPreview()
        } else {
          this.pdfUrl = ''
          this.pdfLoading = false
          this.pdfError = false
        }
      },
      immediate: true
    }
  },
  methods: {
    closePreview() {
      this.$emit('close')
    },
    
    enterFolder() {
      this.$emit('enter-folder', this.selectedFile)
    },
    
    // 判断文件类型
    isImageFile(fileName) {
      const imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp', 'svg']
      const extension = fileName.split('.').pop().toLowerCase()
      return imageExtensions.includes(extension)
    },
    
    isTextFile(fileName) {
      const textExtensions = ['txt', 'md', 'json', 'xml', 'csv', 'log', 'js', 'vue', 'html', 'css', 'scss', 'py', 'java', 'cpp', 'c', 'h']
      const extension = fileName.split('.').pop().toLowerCase()
      return textExtensions.includes(extension)
    },
    
    isPdfFile(fileName) {
      const extension = fileName.split('.').pop().toLowerCase()
      return extension === 'pdf'
    },
    
    isExcelFile(fileName) {
      const excelExtensions = ['xls', 'xlsx', 'csv']
      const extension = fileName.split('.').pop().toLowerCase()
      return excelExtensions.includes(extension)
    },
    
    getFileType(fileName) {
      if (fileName.endsWith('/')) return '文件夹'
      
      const extension = fileName.split('.').pop().toLowerCase()
      const typeMap = {
        'jpg': '图片',
        'jpeg': '图片',
        'png': '图片',
        'gif': '图片',
        'bmp': '图片',
        'webp': '图片',
        'svg': '图片',
        'pdf': 'PDF文档',
        'txt': '文本文件',
        'md': 'Markdown',
        'json': 'JSON',
        'xml': 'XML',
        'csv': 'CSV',
        'xls': 'Excel文件',
        'xlsx': 'Excel文件',
        'doc': 'Word文档',
        'docx': 'Word文档',
        'js': 'JavaScript',
        'vue': 'Vue组件',
        'html': 'HTML',
        'css': 'CSS',
        'scss': 'SCSS'
      }
      return typeMap[extension] || '未知类型'
    },
    
    getFileIconColor() {
      if (!this.selectedFile) return '#666'
      
      const fileName = this.selectedFile.object_name
      if (fileName.endsWith('/')) return '#409eff'
      if (this.isImageFile(fileName)) return '#67c23a'
      if (this.isPdfFile(fileName)) return '#f56c6c'
      if (this.isTextFile(fileName)) return '#909399'
      if (this.isExcelFile(fileName)) return '#e6a23c'
      return '#666'
    },
    
    // 获取文件预览URL
    async getFilePreviewUrl(file) {
      this.loading = true;
      try {
        const { data } = await axios.get('http://localhost:8000/api/files/presigned', {
          params: {
            bucket_name: this.currentBucket,
            object_name: file.minio_obj_name
          }
        });

        if (data.code !== 200) throw new Error(data.msg);
        console.log('Presigned URL 获取成功：', data.data.presigned_url);
        return data.data.presigned_url;

      } catch (error) {
        this.$message.error(error.message);
        return null;
      } finally {
        this.loading = false;
      }
    },
    
    // 加载图片URL
    async loadImageUrl(file) {
      try {
        this.imageUrl = await this.getFilePreviewUrl(file)
      } catch (error) {
        console.error('加载图片URL失败：', error)
        this.imageUrl = ''
      } finally {
        this.imageLoading = false
      }
    },
    
    // 加载文本文件内容
    async loadTextFileContent(file) {
      this.textLoading = true
      try {
        const response = await axios.get(`http://localhost:8000/api/files/content`, {
          params: {
            bucket: this.currentBucket,
            object: file.object_name
          },
          timeout: 10000
        })
        
        if (response.data.code === 200) {
          this.fileTextContent = response.data.data || '文件内容为空'
        } else {
          this.fileTextContent = '文件内容加载失败'
        }
      } catch (error) {
        console.error('加载文件内容失败：', error)
        this.fileTextContent = '文件内容加载失败'
      } finally {
        this.textLoading = false
      }
    },
    
    // 图片加载事件
    handleImageLoad() {
      this.imageLoading = false
    },
    
    handleImageError() {
      this.imageLoading = false
    },
    
    // 下载文件
    downloadFile(file) {
      const downloadUrl = `http://localhost:8000/api/files/download?bucket=${this.currentBucket}&object=${file.object_name}`
      const link = document.createElement('a')
      link.href = downloadUrl
      link.download = file.object_name.split('/').pop()
      document.body.appendChild(link)
      link.click()
      document.body.removeChild(link)
    },
    
    // 新窗口打开
    async openInNewTab(file) {
      try {
        const url = await this.getFilePreviewUrl(file)
        if (url) {
          const newWindow = window.open(url, '_blank')
          if (!newWindow) {
            this.$message.warning('浏览器阻止了弹窗，请允许弹窗或使用下载功能')
          }
        }
      } catch (error) {
        this.$message.error('获取文件链接失败')
      }
    },
    
    // PDF 相关方法
    async initPdfPreview() {
      this.pdfLoading = true
      this.pdfError = false
      this.pdfCurrentPage = 1
      this.pdfTotalPages = 0
      this.pdfZoom = 100
      this.showThumbnails = false
      
      // 加载 PDF URL
      this.pdfUrl = await this.getPdfUrlWithParams()
    },

    async getPdfUrlWithParams() {
      const baseUrl = await this.getFilePreviewUrl(this.selectedFile)
      if (!baseUrl) return null
      
      // 添加 PDF.js 参数来控制显示
      const params = new URLSearchParams({
        zoom: this.pdfZoom / 100,
        page: this.pdfCurrentPage,
        pagemode: 'thumbs'
      })
      return `${baseUrl}#${params.toString()}`
    },

    toggleViewerType() {
      this.pdfViewerType = this.pdfViewerType === 'iframe' ? 'embed' : 'iframe'
    },

    zoomIn() {
      if (this.pdfZoom < 200) {
        this.pdfZoom += 25
      }
    },

    zoomOut() {
      if (this.pdfZoom > 25) {
        this.pdfZoom -= 25
      }
    },

    resetZoom() {
      this.pdfZoom = 100
    },

    previousPage() {
      if (this.pdfCurrentPage > 1) {
        this.pdfCurrentPage--
      }
    },

    nextPage() {
      if (this.pdfCurrentPage < this.pdfTotalPages) {
        this.pdfCurrentPage++
      }
    },

    goToPage(page) {
      this.pdfCurrentPage = page
    },

    toggleThumbnails() {
      this.showThumbnails = !this.showThumbnails
    },

    handlePdfLoad() {
      this.pdfLoading = false
      this.pdfError = false
      // 尝试获取 PDF 页数（这是一个模拟，实际需要从 PDF.js 获取）
      this.simulatePdfPageCount()
    },

    handlePdfError() {
      this.pdfLoading = false
      this.pdfError = true
    },

    retryPdfLoad() {
      this.initPdfPreview()
      // 强制重新渲染 iframe
      this.$forceUpdate()
    },

    simulatePdfPageCount() {
      // 这里应该从实际的 PDF 获取页数
      // 现在使用模拟数据
      setTimeout(() => {
        this.pdfTotalPages = Math.floor(Math.random() * 10) + 1
      }, 1000)
    },

    // 格式化文件大小
    formatFileSize(size) {
      if (size === 0 || !size) return '0 B'
      const units = ['B', 'KB', 'MB', 'GB']
      let index = 0
      let formattedSize = size
      while (formattedSize >= 1024 && index < units.length - 1) {
        formattedSize /= 1024
        index++
      }
      return `${formattedSize.toFixed(2)} ${units[index]}`
    }
  }
}
</script>

<style scoped>
.file-preview-panel {
  height: 100%;
  background: #fff;
  border: 1px solid #e4e7ed;
  border-radius: 4px;
  display: flex;
  flex-direction: column;
  overflow: hidden;
}

.preview-header {
  padding: 15px 20px;
  border-bottom: 1px solid #e4e7ed;
  display: flex;
  justify-content: space-between;
  align-items: center;
  background: #f5f7fa;
  flex-shrink: 0;
}

.header-left {
  display: flex;
  align-items: center;
  flex: 1;
  min-width: 0;
}

.file-icon {
  margin-right: 8px;
  font-size: 16px;
  flex-shrink: 0;
}

.file-name {
  font-weight: 500;
  color: #303133;
  font-size: 14px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.close-btn {
  padding: 5px;
  flex-shrink: 0;
}

.preview-content {
  flex: 1;
  overflow-y: auto;
  padding: 20px;
}

.file-info-section {
  background: #f8f9fa;
  border-radius: 6px;
  padding: 15px;
  margin-bottom: 20px;
  border: 1px solid #e9ecef;
}

.info-row {
  display: flex;
  align-items: center;
  margin-bottom: 8px;
}

.info-row:last-child {
  margin-bottom: 0;
}

.info-label {
  font-size: 12px;
  color: #909399;
  width: 70px;
  flex-shrink: 0;
}

.info-value {
  font-size: 12px;
  color: #606266;
  font-weight: 500;
}

.preview-body {
  min-height: 300px;
}

.folder-preview {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  height: 200px;
  color: #909399;
}

.folder-large-icon {
  font-size: 64px;
  color: #409eff;
  margin-bottom: 15px;
}

.image-preview {
  display: flex;
  flex-direction: column;
}

.image-container {
  display: flex;
  justify-content: center;
  align-items: center;
  min-height: 200px;
  background: #f5f7fa;
  border-radius: 6px;
  margin-bottom: 15px;
  overflow: hidden;
}

.image-container img {
  max-width: 100%;
  max-height: 400px;
  border-radius: 6px;
  box-shadow: 0 2px 8px rgba(0, 0, 0, 0.1);
  object-fit: contain;
}

.image-loading {
  display: flex;
  flex-direction: column;
  align-items: center;
  color: #909399;
}

.image-loading .el-icon {
  font-size: 24px;
  margin-bottom: 10px;
}

.image-actions {
  display: flex;
  justify-content: center;
  gap: 10px;
}

.text-preview {
  display: flex;
  flex-direction: column;
}

.text-toolbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 10px;
  padding: 8px 12px;
  background: #f8f9fa;
  border-radius: 4px;
}

.text-info {
  font-size: 12px;
  color: #606266;
  font-weight: 500;
}

.text-content {
  flex: 1;
}

.pdf-preview {
  display: flex;
  flex-direction: column;
}

.pdf-toolbar {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 10px;
  padding: 8px 12px;
  background: #f8f9fa;
  border-radius: 4px;
}

.pdf-info {
  font-size: 12px;
  color: #606266;
  font-weight: 500;
}

.pdf-actions {
  display: flex;
  gap: 8px;
}

.pdf-container {
  border-radius: 6px;
  overflow: hidden;
  border: 1px solid #e4e7ed;
  position: relative;
  min-height: 500px;
}

.pdf-container.loading {
  display: flex;
  align-items: center;
  justify-content: center;
  background: #f8f9fa;
}

.pdf-container.error {
  display: flex;
  align-items: center;
  justify-content: center;
  background: #fef0f0;
}

.pdf-loading {
  display: flex;
  flex-direction: column;
  align-items: center;
  color: #909399;
}

.pdf-loading .el-icon {
  font-size: 24px;
  margin-bottom: 10px;
}

.pdf-error {
  display: flex;
  flex-direction: column;
  align-items: center;
  color: #f56c6c;
}

.error-icon {
  font-size: 24px;
  margin-bottom: 10px;
}

.pdf-embed {
  border: none;
  border-radius: 6px;
}

.pdf-info-section {
  display: flex;
  align-items: center;
  gap: 10px;
}

.pdf-pages {
  font-size: 12px;
  color: #909399;
  background: #f0f2f5;
  padding: 2px 8px;
  border-radius: 3px;
}

.pdf-navigation {
  margin-left: 10px;
}

.pdf-thumbnails {
  margin-top: 15px;
  border-top: 1px solid #e4e7ed;
  padding-top: 15px;
}

.thumbnails-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 10px;
  font-size: 14px;
  color: #606266;
}

.thumbnails-container {
  display: flex;
  gap: 8px;
  overflow-x: auto;
  padding: 10px 0;
}

.thumbnail-item {
  flex-shrink: 0;
  cursor: pointer;
  border: 2px solid #e4e7ed;
  border-radius: 4px;
  transition: all 0.2s ease;
}

.thumbnail-item:hover {
  border-color: #409eff;
}

.thumbnail-item.active {
  border-color: #409eff;
  background: #ecf5ff;
}

.thumbnail-page {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  width: 60px;
  height: 80px;
  background: #f8f9fa;
  color: #909399;
  font-size: 12px;
}

.thumbnail-page .el-icon {
  font-size: 20px;
  margin-bottom: 4px;
}

.thumbnail-item.active .thumbnail-page {
  background: #409eff;
  color: white;
}

.excel-preview {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  height: 250px;
}

.excel-icon {
  font-size: 48px;
  color: #e6a23c;
  margin-bottom: 15px;
}

.excel-info {
  text-align: center;
  margin-bottom: 20px;
}

.excel-info p {
  margin: 5px 0;
  color: #606266;
}

.excel-hint {
  font-size: 12px;
  color: #909399;
}

.no-preview {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  height: 250px;
  text-align: center;
}

.no-preview-icon {
  font-size: 48px;
  color: #c0c4cc;
  margin-bottom: 15px;
}

.no-preview-info p {
  margin: 5px 0;
}

.file-hint {
  font-size: 12px;
  color: #909399;
  margin-bottom: 20px;
}

.no-file-selected {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  height: 100%;
  color: #909399;
  text-align: center;
}

.no-file-icon {
  font-size: 48px;
  color: #c0c4cc;
  margin-bottom: 15px;
}

.no-file-selected p {
  margin: 5px 0;
}

.hint {
  font-size: 12px;
  color: #c0c4cc;
}

/* 响应式设计 */
@media (max-width: 768px) {
  .preview-content {
    padding: 15px;
  }
  
  .file-info-section {
    padding: 12px;
  }
  
  .image-actions {
    flex-direction: column;
    gap: 8px;
  }
  
  .text-toolbar, .pdf-toolbar {
    flex-direction: column;
    gap: 8px;
    align-items: flex-start;
  }
}
</style>