<template>
  <div class="file-visual-container">
    <FilePreview 
      :selected-file="selectedFile" 
      :current-bucket="currentBucket"
      @close="closePreview"
      @enter-folder="handleEnterFolder"
    />
  </div>
</template>

<script>
import FilePreview from './FilePreview.vue'

export default {
  name: 'FileVisual',
  components: {
    FilePreview
  },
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
  methods: {
    closePreview() {
      this.$emit('close')
    },
    
    handleEnterFolder(folder) {
      this.$emit('enter-folder', folder)
    }
  }
}
</script>

<style scoped>
.file-visual-container {
  height: 100%;
}
</style>