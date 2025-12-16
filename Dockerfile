# 阶段1：基础构建（开发环境）
FROM node:18-alpine AS dev
# 设置工作目录
WORKDIR /app
# 复制包管理文件（利用缓存，避免代码改动重装依赖）
COPY package*.json ./
# 安装依赖（指定淘宝镜像，解决下载慢）
RUN npm install --registry=https://registry.npmmirror.com
# 复制全部代码
COPY . .
# 暴露端口（对应模板默认的 9528 端口）
EXPOSE 80
# 开发环境启动命令（热更新）
CMD ["npm", "run", "dev", "--", "--port", "80", "--host", "0.0.0.0"]
